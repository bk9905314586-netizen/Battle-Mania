<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
require_user();
$rows = db()->query("SELECT id, name, type, upi_id, qr_image_path, instructions FROM payment_methods WHERE is_active = 1 ORDER BY sort_order, id")->fetchAll();
$methods = array_map(fn($r) => [
    'id' => (int)$r['id'], 'name' => $r['name'], 'type' => $r['type'],
    'upi_id' => $r['upi_id'] ?: get_setting('upi_id', ''), 'qr_url' => file_url($r['qr_image_path']),
    'instructions' => $r['instructions'],
], $rows);
json_ok([
    'min_deposit' => (float)get_setting('min_deposit', '10'), 'max_deposit' => (float)get_setting('max_deposit', '10000'),
    'coins_per_rupee' => (float)get_setting('coin_to_rupee_rate', '1'), 'methods' => $methods,
]);
