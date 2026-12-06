<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
[$page, $limit, $offset] = page_params();
$st = db()->prepare('SELECT ticket_ref, subject, message, status, admin_reply, created_at, updated_at FROM support_tickets
                     WHERE user_id = ? ORDER BY id DESC LIMIT ' . ($limit + 1) . ' OFFSET ' . $offset);
$st->execute([$u['id']]);
$rows = $st->fetchAll();
json_ok([
    'items' => array_map(fn($r) => [
        'ticket_ref' => $r['ticket_ref'], 'subject' => $r['subject'], 'message' => $r['message'], 'status' => $r['status'],
        'admin_reply' => $r['admin_reply'], 'created_at' => iso_date($r['created_at']), 'updated_at' => iso_date($r['updated_at']),
    ], array_slice($rows, 0, $limit)),
    'page' => $page, 'has_more' => count($rows) > $limit,
]);
