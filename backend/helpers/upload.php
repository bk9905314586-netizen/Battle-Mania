<?php
// Safe image upload. Returns path relative to backend root, e.g. "uploads/avatars/abc.jpg"
function save_image_upload(array $file, string $subdir, int $maxBytes = 2097152): string {
    if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) json_error('Image upload failed', 422, 'upload_failed');
    if ($file['size'] > $maxBytes) json_error('Image is too large (max ' . round($maxBytes / 1048576) . ' MB)', 422, 'file_too_large');
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($file['tmp_name']);
    $allowed = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
    if (!isset($allowed[$mime]) || @getimagesize($file['tmp_name']) === false) {
        json_error('Only JPG, PNG or WEBP images are allowed', 422, 'invalid_image');
    }
    $subdir = preg_replace('/[^a-z0-9_]/i', '', $subdir);
    $dir = UPLOAD_DIR . $subdir . '/';
    if (!is_dir($dir) && !mkdir($dir, 0755, true)) json_error('Upload folder is not writable', 500, 'server_error');
    $name = bin2hex(random_bytes(16)) . '.' . $allowed[$mime];
    if (!move_uploaded_file($file['tmp_name'], $dir . $name)) json_error('Could not save image', 500, 'server_error');
    return 'uploads/' . $subdir . '/' . $name;
}
function delete_upload(?string $relPath): void {
    if (!$relPath || strpos($relPath, 'uploads/') !== 0 || strpos($relPath, '..') !== false) return;
    $full = dirname(UPLOAD_DIR) . '/' . $relPath;
    if (is_file($full)) @unlink($full);
}
