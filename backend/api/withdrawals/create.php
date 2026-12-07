<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
rate_limit('withdraw', (string)$u['id'], 5, 3600);

$method = str_in('method', 20);
$amount = round((float)(input()['amount'] ?? 0), 2);
$min = (float)get_setting('min_withdrawal', '50');
$max = (float)get_setting('max_withdrawal', '5000');

$flag = ['bank' => 'withdraw_bank_enabled', 'upi' => 'withdraw_upi_enabled', 'google_play' => 'withdraw_gplay_enabled'];
if (!isset($flag[$method]) || get_setting($flag[$method], '1') !== '1') {
    json_error('This withdrawal method is not available', 422, 'validation_error', ['method' => 'Choose a valid method']);
}

$e = [];
if ($amount < $min || $amount > $max) $e['amount'] = "Amount must be between $min and $max";
$holder = $accNo = $ifsc = $bank = $upi = null;
if ($method === 'bank') {
    $holder = str_in('account_holder', 100);
    $accNo  = preg_replace('/\s+/', '', str_in('account_number', 30));
    $ifsc   = strtoupper(str_in('ifsc_code', 15));
    $bank   = str_in('bank_name', 100);
    if (!preg_match('/^[\p{L} .\'-]{2,100}$/u', $holder)) $e['account_holder'] = 'Enter the account holder name';
    if (!preg_match('/^[0-9]{9,18}$/', $accNo)) $e['account_number'] = 'Enter a valid account number';
    if (!preg_match('/^[A-Z]{4}0[A-Z0-9]{6}$/', $ifsc)) $e['ifsc_code'] = 'Enter a valid IFSC code';
    if ($bank === '') $e['bank_name'] = 'Enter the bank name';
} elseif ($method === 'upi') {
    $upi = str_in('upi_id', 100);
    if (!preg_match('/^[A-Za-z0-9.\-_]{2,60}@[A-Za-z]{2,30}$/', $upi)) $e['upi_id'] = 'Enter a valid UPI ID';
}

$amtCents = to_cents($amount);
$chargeCents = withdraw_charge_cents($amtCents);
$netCents = $amtCents - $chargeCents;
if ($netCents <= 0) $e['amount'] = 'Amount is too low after charges';
if ($e) json_error('Please correct the highlighted fields', 422, 'validation_error', $e);

$pdo = db();
$open = $pdo->prepare("SELECT COUNT(*) FROM withdrawals WHERE user_id = ? AND status IN ('pending','processing')");
$open->execute([$u['id']]);
if ((int)$open->fetchColumn() >= 3) json_error('You already have 3 pending withdrawal requests', 409, 'too_many_pending');

$ref = gen_ref('WD');
try {
    $pdo->beginTransaction();
    $pdo->prepare('INSERT INTO withdrawals (request_id, user_id, method, amount, charge, net_amount, account_holder, account_number, ifsc_code, bank_name, upi_id)
                   VALUES (?,?,?,?,?,?,?,?,?,?,?)')
        ->execute([$ref, $u['id'], $method, fmt_cents($amtCents), fmt_cents($chargeCents), fmt_cents($netCents), $holder, $accNo, $ifsc, $bank, $upi]);
    $wid = (int)$pdo->lastInsertId();
    // Coins are deducted immediately (reserved). If the admin rejects, they are refunded automatically.
    $w = wallet_apply($pdo, $u['id'], 'withdrawal', 'debit', $amount, [
        'description' => 'Withdrawal request ' . $ref, 'reference_type' => 'withdrawal', 'reference_id' => $wid,
    ]);
    $pdo->commit();
} catch (WalletException $ex) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    if (in_array($ex->errCode, ['insufficient_balance', 'insufficient_winning'], true)) json_error('Only winning coins can be withdrawn. Not enough winning coins.', 402, 'insufficient_winning');
    throw $ex;
}
json_ok([
    'request_id' => $ref, 'status' => 'pending', 'amount' => $amount,
    'charge' => $chargeCents / 100, 'net_amount' => $netCents / 100, 'wallet_balance' => (float)$w['balance_after'], 'winning_balance' => (float)$w['winning_after'],
], 'Withdrawal request submitted');
