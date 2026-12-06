<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$rows = db()->query('SELECT id, name, description, image_path FROM categories WHERE is_active = 1 ORDER BY sort_order, id')->fetchAll();
json_ok(['items' => array_map(fn($r) => [
    'id' => (int)$r['id'], 'name' => $r['name'], 'description' => $r['description'], 'image_url' => file_url($r['image_path']),
], $rows)]);
