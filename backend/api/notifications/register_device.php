<?php
// Flutter sends its Firebase token after login so the server can push notifications.
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
$t = str_in('fcm_token', 255);
if (strlen($t) < 20) json_error('Invalid device token', 422, 'validation_error');
db()->prepare('INSERT INTO user_devices (user_id, fcm_token) VALUES (?,?)
               ON DUPLICATE KEY UPDATE user_id = VALUES(user_id), updated_at = UTC_TIMESTAMP()')->execute([$u['id'], $t]);
json_ok([], 'Device registered');
