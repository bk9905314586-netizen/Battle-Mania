<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
[$page, $limit, $offset] = page_params();
$pdo = db();
$st = $pdo->prepare(
    "SELECT un.id AS inbox_id, n.title, n.message, n.type, n.tournament_id, n.match_id, un.is_read, n.created_at
     FROM user_notifications un JOIN notifications n ON n.id = un.notification_id
     WHERE un.user_id = ? ORDER BY un.id DESC LIMIT " . ($limit + 1) . " OFFSET " . $offset
);
$st->execute([$u['id']]);
$rows = $st->fetchAll();
$hasMore = count($rows) > $limit;
$uc = $pdo->prepare('SELECT COUNT(*) FROM user_notifications WHERE user_id = ? AND is_read = 0');
$uc->execute([$u['id']]);
json_ok([
    'unread_count' => (int)$uc->fetchColumn(),
    'items' => array_map(fn($r) => [
        'id' => (int)$r['inbox_id'], 'title' => $r['title'], 'message' => $r['message'], 'type' => $r['type'],
        'tournament_id' => $r['tournament_id'] !== null ? (int)$r['tournament_id'] : null,
        'match_id' => $r['match_id'] !== null ? (int)$r['match_id'] : null,
        'is_read' => (bool)$r['is_read'], 'created_at' => iso_date($r['created_at']),
    ], array_slice($rows, 0, $limit)),
    'page' => $page, 'has_more' => $hasMore,
]);
