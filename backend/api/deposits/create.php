<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
rate_limit('deposit', (string)$u['id'], 10, 3600);

$amount = round((float)(input()['amount'] ?? 0), 2);
$methodId = (int)(input()['payment_method_id'] ?? 0);
$utr = strtoupper(str_in('utr_number', 30));
$min = (float)get_setting('min_deposit', '10');
$max = (float)get_setting('max_deposit', '10000');
$rate = (float)get_setting('coin_to_rupee_rate', '1');   // coins given per Rs 1

$e = [];
if ($amount < $min || $amount > $max) $e['amount'] = "Amount must be between $min and $max";
if (!preg_match('/^[A-Z0-9]{10,30}$/', $utr)) $e['utr_number'] = 'Enter the correct UTR / transaction reference number';
$pdo = db();
$mq = $pdo->prepare('SELECT id FROM payment_methods WHERE id = ? AND is_active = 1');
$mq->execute([$methodId]);
if (!$mq->fetchColumn()) $e['payment_method_id'] = 'Choose a payment method';
if ($e) json_error('Please correct the highlighted fields', 422, 'validation_error', $e);

// NOTE: coins are NOT credited here. An admin (or the payment gateway webhook) verifies the payment first.
$ref = gen_ref('DEP');
try {
    $pdo->prepare('INSERT INTO deposits (deposit_ref, user_id, payment_method_id, amount, coins, utr_number) VALUES (?,?,?,?,?,?)')
        ->execute([$ref, $u['id'], $methodId, number_format($amount, 2, '.', ''), number_format($amount * $rate, 2, '.', ''), $utr]);
} catch (PDOException $ex) {
    if ((int)($ex->errorInfo[1] ?? 0) === 1062) json_error('This UTR has already been submitted', 409, 'duplicate', ['utr_number' => 'This UTR has already been submitted']);
    throw $ex;
}
json_ok(['deposit_ref' => $ref, 'status' => 'pending'], 'Deposit request submitted. Coins will be added after verification.');
