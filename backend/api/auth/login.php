<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
check_maintenance();

$id   = strtolower(str_in('identifier', 150));   // mobile, email or username
$pass = raw_in('password');
if ($id === '' || $pass === '') json_error('Enter your mobile/email and password', 422, 'validation_error');

rate_limit('login_ip', client_ip(), 30, 900);
rate_limit('login_id', $id, 8, 900);

$mobile = norm_mobile($id);
$st = db()->prepare('SELECT id, password_hash, status FROM users WHERE mobile = ? OR email = ? OR username = ? LIMIT 1');
$st->execute([$mobile, $id, $id]);
$u = $st->fetch();

// Same work and same message whether the account exists or not
$hash = $u['password_hash'] ?? '$2y$10$usesomesillystringforsaltexample.uOQ5q0x2tL3m0d0bYk3vN1h1a2y3C';
if (!password_verify($pass, $hash) || !$u) json_error('Incorrect mobile/email or password', 401, 'invalid_credentials');
if ($u['status'] !== 'active') json_error('Your account has been blocked', 403, 'account_blocked');

if (password_needs_rehash($u['password_hash'], PASSWORD_DEFAULT)) {
    db()->prepare('UPDATE users SET password_hash = ? WHERE id = ?')->execute([password_hash($pass, PASSWORD_DEFAULT), $u['id']]);
}
db()->prepare('UPDATE users SET last_login_at = UTC_TIMESTAMP() WHERE id = ?')->execute([$u['id']]);

json_ok(['token' => issue_token((int)$u['id']), 'user' => user_payload((int)$u['id'])], 'Login successful');
