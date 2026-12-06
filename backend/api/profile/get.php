<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
json_ok(['user' => user_payload($u['id'])]);
