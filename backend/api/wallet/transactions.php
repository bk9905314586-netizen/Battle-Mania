<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();

// filter: all | deposit | withdrawal | winning | entry_fee | refund
$map = [
    'deposit'   => ['deposit'],
    'withdrawal'=> ['withdrawal'],
    'winning'   => ['winning', 'kill_reward'],
    'entry_fee' => ['entry_fee'],
    'refund'    => ['refund'],
];
$filter = $_GET['filter'] ?? 'all';
$page   = max(1, (int)($_GET['page'] ?? 1));
$limit  = min(50, max(1, (int)($_GET['limit'] ?? 20)));

$sql = 'SELECT txn_id, type, direction, amount, balance_before, balance_after, status, description, created_at
        FROM wallet_transactions WHERE user_id = :uid';
if (isset($map[$filter])) {
    $in = implode(',', array_map(fn($t) => "'" . $t . "'", $map[$filter])); // values come from the fixed whitelist above
    $sql .= " AND type IN ($in)";
}
$sql .= ' ORDER BY id DESC LIMIT :lim OFFSET :off';

$st = db()->prepare($sql);
$st->bindValue(':uid', $u['id'], PDO::PARAM_INT);
$st->bindValue(':lim', $limit + 1, PDO::PARAM_INT);   // one extra row tells us if there is a next page
$st->bindValue(':off', ($page - 1) * $limit, PDO::PARAM_INT);
$st->execute();
$rows = $st->fetchAll();
$hasMore = count($rows) > $limit;
$rows = array_slice($rows, 0, $limit);

$items = array_map(fn($r) => [
    'txn_id' => $r['txn_id'], 'type' => $r['type'], 'direction' => $r['direction'],
    'amount' => (float)$r['amount'],
    'balance_before' => (float)$r['balance_before'], 'balance_after' => (float)$r['balance_after'],
    'status' => $r['status'], 'description' => $r['description'], 'created_at' => iso_date($r['created_at']),
], $rows);

json_ok(['items' => $items, 'page' => $page, 'has_more' => $hasMore]);
