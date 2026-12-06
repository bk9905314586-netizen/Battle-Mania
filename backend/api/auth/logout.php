<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
db()->prepare('UPDATE auth_tokens SET revoked = 1 WHERE id = ?')->execute([$u['token_id']]);
json_ok([], 'Logged out');
