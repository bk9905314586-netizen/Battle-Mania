<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
$pdo = db();
$user = user_payload($u['id']);

$keys = leaderboard_keys();
$periods = [];
$ps = $pdo->prepare('SELECT winning_coins, total_kills, matches_played, matches_won FROM leaderboard_stats WHERE user_id = ? AND period_type = ? AND period_key = ?');
foreach ($keys as $type => $key) {
    $ps->execute([$u['id'], $type, $key]);
    $r = $ps->fetch();
    $periods[$type] = $r
        ? ['winning_coins' => (float)$r['winning_coins'], 'kills' => (int)$r['total_kills'], 'matches' => (int)$r['matches_played'], 'wins' => (int)$r['matches_won']]
        : ['winning_coins' => 0.0, 'kills' => 0, 'matches' => 0, 'wins' => 0];
}

$rc = $pdo->prepare(
    'SELECT m.name, m.match_code, r.position, r.kills, r.total_reward, r.credited_at
     FROM match_results r JOIN matches m ON m.id = r.match_id
     WHERE r.user_id = ? AND r.reward_credited = 1 ORDER BY r.id DESC LIMIT 10'
);
$rc->execute([$u['id']]);

json_ok([
    'total_matches' => $user['total_matches'], 'total_wins' => $user['total_wins'], 'total_kills' => $user['total_kills'],
    'total_winning_coins' => $user['total_winning_coins'], 'win_percentage' => $user['win_percentage'],
    'periods' => $periods,
    'recent_results' => array_map(fn($r) => [
        'match_name' => $r['name'], 'match_code' => $r['match_code'], 'position' => $r['position'] !== null ? (int)$r['position'] : null,
        'kills' => (int)$r['kills'], 'reward' => (float)$r['total_reward'], 'date' => iso_date($r['credited_at']),
    ], $rc->fetchAll()),
]);
