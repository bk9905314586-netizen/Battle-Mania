<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
[$page, $limit, $offset] = page_params();
$st = db()->prepare("SELECT deposit_ref, amount, coins, utr_number, status, admin_note, created_at, verified_at
                     FROM deposits WHERE user_id = ? ORDER BY id DESC LIMIT " . ($limit + 1) . " OFFSET " . $offset);
$st->execute([$u['id']]);
$rows = $st->fetchAll();
$hasMore = count($rows) > $limit;
$items = array_map(fn($r) => [
    'deposit_ref' => $r['deposit_ref'], 'amount' => (float)$r['amount'], 'coins' => (float)$r['coins'],
    'utr_number' => $r['utr_number'], 'status' => $r['status'], 'note' => $r['admin_note'],
    'created_at' => iso_date($r['created_at']), 'verified_at' => iso_date($r['verified_at']),
], array_slice($rows, 0, $limit));
json_ok(['items' => $items, 'page' => $page, 'has_more' => $hasMore]);
