<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$rows = db()->query('SELECT id, title, description, image_path, link_url FROM banners WHERE is_active = 1 ORDER BY sort_order, id')->fetchAll();
json_ok(['items' => array_map(fn($r) => [
    'id' => (int)$r['id'], 'title' => $r['title'], 'description' => $r['description'],
    'image_url' => file_url($r['image_path']), 'link_url' => $r['link_url'],
], $rows)]);
