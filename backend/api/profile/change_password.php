<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
rate_limit('chgpass', (string)$u['id'], 5, 900);

$cur = raw_in('current_password');
$new = raw_in('new_password');
$con = raw_in('confirm_password');

$st = db()->prepare('SELECT password_hash FROM users WHERE id = ?');
$st->execute([$u['id']]);
if (!password_verify($cur, (string)$st->fetchColumn())) {
    json_error('Current password is incorrect', 422, 'validation_error', ['current_password' => 'Current password is incorrect']);
}
if ($err = password_error($new)) json_error($err, 422, 'validation_error', ['new_password' => $err]);
if ($new !== $con) json_error('Passwords do not match', 422, 'validation_error', ['confirm_password' => 'Passwords do not match']);

$pdo = db();
$pdo->beginTransaction();
$pdo->prepare('UPDATE users SET password_hash = ? WHERE id = ?')->execute([password_hash($new, PASSWORD_DEFAULT), $u['id']]);
// log out every other device
$pdo->prepare('UPDATE auth_tokens SET revoked = 1 WHERE user_id = ? AND id <> ?')->execute([$u['id'], $u['token_id']]);
$pdo->commit();
json_ok([], 'Password changed');
