<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
[$page, $limit, $offset] = page_params();

// The redeem code is joined only when it is assigned to THIS user's withdrawal.
$st = db()->prepare(
    "SELECT w.request_id, w.method, w.amount, w.charge, w.net_amount, w.status, w.admin_note, w.payout_reference,
            w.account_holder, w.account_number, w.ifsc_code, w.bank_name, w.upi_id, w.created_at, w.processed_at,
            rc.code AS redeem_code, rc.status AS redeem_status
     FROM withdrawals w
     LEFT JOIN redeem_codes rc ON rc.assigned_withdrawal_id = w.id AND rc.assigned_user_id = w.user_id
     WHERE w.user_id = ? ORDER BY w.id DESC LIMIT " . ($limit + 1) . " OFFSET " . $offset
);
$st->execute([$u['id']]);
$rows = $st->fetchAll();
$hasMore = count($rows) > $limit;
$instr = get_setting('redeem_instructions', 'Open Google Play Store > Profile > Payments & subscriptions > Redeem code, then enter the code.');

$items = array_map(function ($r) use ($instr) {
    $showCode = $r['method'] === 'google_play' && $r['redeem_code'] && in_array($r['status'], ['approved', 'completed'], true);
    return [
        'request_id' => $r['request_id'], 'method' => $r['method'],
        'amount' => (float)$r['amount'], 'charge' => (float)$r['charge'], 'net_amount' => (float)$r['net_amount'],
        'status' => $r['status'], 'note' => $r['admin_note'], 'payout_reference' => $r['method'] === 'google_play' ? null : $r['payout_reference'],
        'account_holder' => $r['account_holder'], 'account_number' => mask_account($r['account_number']),
        'ifsc_code' => $r['ifsc_code'], 'bank_name' => $r['bank_name'], 'upi_id' => $r['upi_id'],
        'created_at' => iso_date($r['created_at']), 'processed_at' => iso_date($r['processed_at']),
        'redeem_code' => $showCode ? $r['redeem_code'] : null,
        'redeem_status' => $showCode ? $r['redeem_status'] : null,
        'redeem_instructions' => $r['method'] === 'google_play' ? $instr : null,
    ];
}, array_slice($rows, 0, $limit));
json_ok(['items' => $items, 'page' => $page, 'has_more' => $hasMore]);
