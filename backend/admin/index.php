<?php
require_once __DIR__ . '/inc/init.php';
require_admin();
$s = [
    'Registered users' => scalar('SELECT COUNT(*) FROM users'),
    'Active users (not blocked)' => scalar("SELECT COUNT(*) FROM users WHERE status = 'active'"),
    'Total tournaments' => scalar('SELECT COUNT(*) FROM tournaments'),
    'Total matches' => scalar('SELECT COUNT(*) FROM matches'),
    'Total deposits (approved)' => money(scalar("SELECT COALESCE(SUM(amount),0) FROM deposits WHERE status = 'approved'")),
    'Pending deposits' => scalar("SELECT COUNT(*) FROM deposits WHERE status = 'pending'"),
    'Pending withdrawals' => scalar("SELECT COUNT(*) FROM withdrawals WHERE status IN ('pending','processing')"),
    'Completed withdrawals' => scalar("SELECT COUNT(*) FROM withdrawals WHERE status = 'completed'"),
    'Winning coins distributed' => money(scalar('SELECT COALESCE(SUM(total_reward),0) FROM match_results WHERE reward_credited = 1')),
    'Tournament entries' => scalar("SELECT COUNT(*) FROM tournament_participants WHERE status IN ('joined','refunded')"),
];
page_head('Dashboard');
echo '<div class="grid">';
foreach ($s as $k => $v) echo '<div class="stat"><b>' . h($v) . '</b><span>' . h($k) . '</span></div>';
echo '</div>';
echo '<h2>Recent admin activity</h2><div class="card scroll"><table><tr><th>Time (IST)</th><th>Admin</th><th>Action</th><th>Details</th></tr>';
foreach (rows('SELECT l.*, a.name FROM admin_activity_logs l LEFT JOIN admin_users a ON a.id = l.admin_id ORDER BY l.id DESC LIMIT 15') as $l)
    echo '<tr><td>' . h(ist_fmt($l['created_at'])) . '</td><td>' . h($l['name']) . '</td><td>' . h($l['action']) . '</td><td class="wrapc muted">' . h($l['details']) . '</td></tr>';
echo '</table></div>';
page_foot();
