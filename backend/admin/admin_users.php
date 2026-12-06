<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['super_admin']);
$roles = ['super_admin' => 'Super admin (everything)', 'manager' => 'Manager (tournaments, content)', 'finance' => 'Finance (deposits, withdrawals)', 'support' => 'Support (users, tickets)'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    if ($act === 'create') {
        $name = post_str('name', 100); $email = strtolower(post_str('email', 150)); $pass = (string)($_POST['password'] ?? ''); $role = post_str('role', 20);
        if ($name === '' || !valid_email($email) || strlen($pass) < 10 || !isset($roles[$role])) flash('Enter name, valid email, role and a password of 10+ characters', 'err');
        else try {
            db()->prepare('INSERT INTO admin_users (name, email, password_hash, role) VALUES (?,?,?,?)')->execute([$name, $email, password_hash($pass, PASSWORD_DEFAULT), $role]);
            admin_log('admin.create', 'admin', (int)db()->lastInsertId(), ['email' => $email, 'role' => $role]); flash('Admin created');
        } catch (PDOException $e) { if ((int)($e->errorInfo[1] ?? 0) === 1062) flash('That email is already used', 'err'); else throw $e; }
    } elseif ($act === 'toggle' && $id !== $adm['id']) {
        db()->prepare('UPDATE admin_users SET is_active = 1 - is_active WHERE id = ?')->execute([$id]); admin_log('admin.toggle', 'admin', $id); flash('Updated');
    } elseif ($act === 'password') {
        $pass = (string)($_POST['password'] ?? '');
        if (strlen($pass) < 10) flash('Password must be at least 10 characters', 'err');
        else { db()->prepare('UPDATE admin_users SET password_hash = ?, failed_logins = 0, locked_until = NULL WHERE id = ?')->execute([password_hash($pass, PASSWORD_DEFAULT), $id]); admin_log('admin.password', 'admin', $id); flash('Password changed'); }
    }
    redirect('admin_users.php');
}
page_head('Admins');
echo '<div class="card"><h3>Add admin</h3><form method="post">' . csrf_field() . '<input type="hidden" name="action" value="create"><div class="cols">' . f_input('Name', 'name', '', 'text', 'required') . f_input('Email', 'email', '', 'email', 'required') .
     f_input('Password (10+ characters)', 'password', '', 'password', 'required minlength="10" autocomplete="new-password"') . f_select('Role', 'role', $roles, 'manager') . '</div><button class="btn">Create</button></form></div>';
echo '<div class="card scroll"><table><tr><th>Name</th><th>Email</th><th>Role</th><th>Status</th><th>Last login</th><th></th></tr>';
foreach (rows('SELECT * FROM admin_users ORDER BY id') as $a)
    echo '<tr><td>' . h($a['name']) . '</td><td>' . h($a['email']) . '</td><td>' . h($a['role']) . '</td><td>' . badge($a['is_active'] ? 'active' : 'blocked') . '</td><td>' . h(ist_fmt($a['last_login_at'])) . '</td><td class="row">' .
         ((int)$a['id'] !== $adm['id'] ? '<form method="post" class="inline">' . csrf_field() . '<input type="hidden" name="action" value="toggle"><input type="hidden" name="id" value="' . (int)$a['id'] . '"><button class="btn sm ghost">' . ($a['is_active'] ? 'Disable' : 'Enable') . '</button></form>' : '') .
         '<form method="post" class="inline" data-confirm="Change this admin\'s password?">' . csrf_field() . '<input type="hidden" name="action" value="password"><input type="hidden" name="id" value="' . (int)$a['id'] . '"><input type="password" name="password" placeholder="New password" style="width:150px" minlength="10" autocomplete="new-password"><button class="btn sm">Set</button></form></td></tr>';
echo '</table></div>';
page_foot();
