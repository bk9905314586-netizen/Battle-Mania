<?php
require_once __DIR__ . '/inc/init.php';
if (admin()) redirect('index.php');
$err = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    csrf_check();
    rate_limit('admin_login', client_ip(), 20, 900);
    $email = strtolower(trim((string)($_POST['email'] ?? '')));
    $pass = (string)($_POST['password'] ?? '');
    $a = row('SELECT * FROM admin_users WHERE email = ?', [$email]);
    $hash = $a['password_hash'] ?? '$2y$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ012345';
    $okPass = password_verify($pass, $hash);
    if ($a && $a['locked_until'] && strtotime($a['locked_until'] . ' UTC') > time()) {
        $err = 'Account temporarily locked. Try again in a few minutes.';
    } elseif (!$a || !(int)$a['is_active'] || !$okPass) {
        if ($a) {
            $fails = (int)$a['failed_logins'] + 1;
            db()->prepare('UPDATE admin_users SET failed_logins = ?, locked_until = ? WHERE id = ?')
                ->execute([$fails >= 5 ? 0 : $fails, $fails >= 5 ? gmdate('Y-m-d H:i:s', time() + 900) : null, $a['id']]);
        }
        $err = 'Incorrect email or password.';
    } else {
        session_regenerate_id(true);
        $_SESSION['admin'] = ['id' => (int)$a['id'], 'name' => $a['name'], 'role' => $a['role']];
        $_SESSION['last'] = time();
        db()->prepare('UPDATE admin_users SET failed_logins = 0, locked_until = NULL, last_login_at = UTC_TIMESTAMP() WHERE id = ?')->execute([$a['id']]);
        admin_log('admin.login');
        redirect('index.php');
    }
}
?>
<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Admin Login</title><link rel="stylesheet" href="assets/style.css"></head>
<body><div class="login"><div class="card"><h1><?= h(get_setting('app_name', 'BATTLE MANIA')) ?></h1>
<?php if ($err) echo '<div class="flash err">' . h($err) . '</div>'; ?>
<form method="post"><?= csrf_field() ?>
<?= f_input('Email', 'email', '', 'email', 'required autofocus') ?>
<?= f_input('Password', 'password', '', 'password', 'required') ?>
<button class="btn" style="width:100%">Login</button></form></div></div></body></html>
