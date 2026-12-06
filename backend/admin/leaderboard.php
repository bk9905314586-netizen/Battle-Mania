<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['manager', 'finance', 'support']);
$period = $_GET['period'] ?? 'daily';
$keys = leaderboard_keys();
if (!isset($keys[$period])) $period = 'daily';
$sort = ($_GET['sort'] ?? 'coins') === 'kills' ? 'kills' : 'coins';
$order = $sort === 'kills' ? 'l.total_kills DESC, l.winning_coins DESC' : 'l.winning_coins DESC, l.total_kills DESC';
page_head('Leaderboard');
echo '<div class="tabs">';
foreach (['daily' => 'Daily', 'weekly' => 'Weekly', 'monthly' => 'Monthly', 'all_time' => 'All time'] as $k => $l) echo '<a class="' . ($period === $k ? 'on' : '') . '" href="?period=' . $k . '&sort=' . $sort . '">' . $l . '</a>';
echo '<a class="' . ($sort === 'coins' ? 'on' : '') . '" href="?period=' . $period . '&sort=coins">By coins</a><a class="' . ($sort === 'kills' ? 'on' : '') . '" href="?period=' . $period . '&sort=kills">By kills</a></div>';
echo '<p class="muted">Period key: ' . h($keys[$period]) . ' (IST). Rankings are built only from approved match results.</p><div class="card scroll"><table><tr><th>#</th><th>User</th><th>Winning coins</th><th>Kills</th><th>Matches</th><th>Wins</th></tr>';
$i = 0;
foreach (rows("SELECT l.*, u.username FROM leaderboard_stats l JOIN users u ON u.id = l.user_id WHERE l.period_type = ? AND l.period_key = ? ORDER BY $order LIMIT 100", [$period, $keys[$period]]) as $r) {
    $i++; echo '<tr><td>' . $i . '</td><td><a href="user_view.php?id=' . (int)$r['user_id'] . '">' . h($r['username']) . '</a></td><td>' . money($r['winning_coins']) . '</td><td>' . (int)$r['total_kills'] . '</td><td>' . (int)$r['matches_played'] . '</td><td>' . (int)$r['matches_won'] . '</td></tr>';
}
echo '</table></div><h2>Recent reward records</h2><div class="card scroll"><table><tr><th>Credited (IST)</th><th>Match</th><th>User</th><th>Pos</th><th>Kills</th><th>Position</th><th>Kill</th><th>Bonus</th><th>Total</th></tr>';
foreach (rows('SELECT r.*, m.name, m.match_code, u.username FROM match_results r JOIN matches m ON m.id = r.match_id JOIN users u ON u.id = r.user_id WHERE r.reward_credited = 1 ORDER BY r.id DESC LIMIT 50') as $r)
    echo '<tr><td>' . h(ist_fmt($r['credited_at'])) . '</td><td>' . h($r['name'] . ' (' . $r['match_code'] . ')') . '</td><td>' . h($r['username']) . '</td><td>' . h($r['position']) . '</td><td>' . (int)$r['kills'] . '</td><td>' . money($r['position_reward']) .
         '</td><td>' . money($r['kill_reward']) . '</td><td>' . money($r['bonus_reward']) . '</td><td><b>' . money($r['total_reward']) . '</b></td></tr>';
echo '</table></div>';
page_foot();
