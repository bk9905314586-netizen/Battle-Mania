<?php
// Public. ?type=terms | privacy | about
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$map = ['terms' => 'terms_conditions', 'privacy' => 'privacy_policy', 'about' => 'about_us'];
$type = $_GET['type'] ?? '';
if (!isset($map[$type])) json_error('Invalid page', 422, 'validation_error');
json_ok(['type' => $type, 'content' => (string)get_setting($map[$type], '')]);
