<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
$in = input();
if (!empty($in['all'])) {
    db()->prepare('UPDATE user_notifications SET is_read = 1, read_at = UTC_TIMESTAMP() WHERE user_id = ? AND is_read = 0')->execute([$u['id']]);
} else {
    $id = (int)($in['id'] ?? 0);
    db()->prepare('UPDATE user_notifications SET is_read = 1, read_at = UTC_TIMESTAMP() WHERE id = ? AND user_id = ? AND is_read = 0')->execute([$id, $u['id']]);
}
json_ok([], 'Marked as read');
