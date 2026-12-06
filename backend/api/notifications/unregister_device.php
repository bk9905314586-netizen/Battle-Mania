<?php
// Call before logout so this phone stops getting the old account's notifications.
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
db()->prepare('DELETE FROM user_devices WHERE user_id = ? AND fcm_token = ?')->execute([$u['id'], str_in('fcm_token', 255)]);
json_ok([], 'Device removed');
