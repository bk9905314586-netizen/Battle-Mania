<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['manager', 'finance', 'support']);
$q = trim((string)($_GET['q'] ?? ''));
$page = cur_page(); $per = 25;
$where = ''; $args = [];
if ($q !== '') {
    $like = '%' . str_replace(['\\', '%', '_'], ['\\\\', '\\%', '\\_'], $q) . '%';
    $where = 'WHERE u.username LIKE ? OR u.email LIKE ? OR u.mobile LIKE ? OR u.player_id LIKE ?';
    $args = [$like, $like, $like, $like];
}
$total = (int)scalar("SELECT COUNT(*) FROM users u $where", $args);
$list = rows("SELECT u.id, u.player_id, u.username, u.first_name, u.last_name, u.mobile, u.email, u.status, u.created_at, w.balance
              FROM users u LEFT JOIN wallets w ON w.user_id = u.id $where ORDER BY u.id DESC LIMIT $per OFFSET " . (($page - 1) * $per), $args);
page_head('Users');
echo '<form method="get" class="row card"><input style="max-width:340px" name="q" value="' . h($q) . '" placeholder="Search username, email, mobile, player ID"><button class="btn">Search</button></form>';
echo '<div class="card scroll"><table><tr><th>Player ID</th><th>Username</th><th>Name</th><th>Mobile</th><th>Email</th><th>Coins</th><th>Status</th><th>Joined</th><th></th></tr>';
foreach ($list as $u)
    echo '<tr><td>' . h($u['player_id']) . '</td><td>' . h($u['username']) . '</td><td>' . h($u['first_name'] . ' ' . $u['last_name']) . '</td><td>' . h($u['mobile']) . '</td><td>' . h($u['email']) .
         '</td><td>' . money($u['balance']) . '</td><td>' . badge($u['status']) . '</td><td>' . h(ist_fmt($u['created_at'], 'd M Y')) . '</td><td><a class="btn sm ghost" href="user_view.php?id=' . (int)$u['id'] . '">View</a></td></tr>';
echo '</table></div>' . pager($total, $per, $page) . '<p class="muted">' . $total . ' users</p>';
page_foot();
