<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
if (empty($_FILES['avatar'])) json_error('Choose an image', 422, 'validation_error');

$pdo = db();
$old = $pdo->prepare('SELECT avatar_path FROM user_profiles WHERE user_id = ?');
$old->execute([$u['id']]);
$oldPath = $old->fetchColumn() ?: null;

$path = save_image_upload($_FILES['avatar'], 'avatars', 2 * 1024 * 1024);
$pdo->prepare('UPDATE user_profiles SET avatar_path = ? WHERE user_id = ?')->execute([$path, $u['id']]);
delete_upload($oldPath);
json_ok(['avatar_url' => avatar_url($path)], 'Profile photo updated');
