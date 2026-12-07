<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();

// period: daily | weekly | monthly | all_time     sort: coins | kills
$period = $_GET['period'] ?? 'daily';
$sort = ($_GET['sort'] ?? 'coins') === 'kills' ? 'kills' : 'coins';
$keys = leaderboard_keys();
if (!isset($keys[$period])) json_error('Invalid period', 422, 'validation_error');
$key = $keys[$period];
$pdo = db();

$order = $sort === 'kills' ? 'l.total_kills DESC, l.winning_coins DESC' : 'l.winning_coins DESC, l.total_kills DESC';
$st = $pdo->prepare(
    "SELECT l.user_id, l.winning_coins, l.total_kills, l.matches_played, l.matches_won, u.username, p.avatar_path
     FROM leaderboard_stats l
     JOIN users u ON u.id = l.user_id AND u.status = 'active'
     LEFT JOIN user_profiles p ON p.user_id = u.id
     WHERE l.period_type = ? AND l.period_key = ? AND (l.winning_coins > 0 OR l.total_kills > 0)
     ORDER BY $order, l.user_id LIMIT 100"
);
$st->execute([$period, $key]);
$rank = 0;
$items = array_map(function ($r) use (&$rank, $u) {
    $rank++;
    return [
        'rank' => $rank, 'username' => $r['username'], 'avatar_url' => avatar_url($r['avatar_path']),
        'winning_coins' => (float)$r['winning_coins'], 'total_kills' => (int)$r['total_kills'],
        'matches_played' => (int)$r['matches_played'], 'matches_won' => (int)$r['matches_won'],
        'is_me' => (int)$r['user_id'] === $u['id'],
    ];
}, $st->fetchAll());

// My own rank (even when I am outside the top 100)
$me = null;
$ms = $pdo->prepare('SELECT winning_coins, total_kills, matches_played, matches_won FROM leaderboard_stats WHERE user_id = ? AND period_type = ? AND period_key = ?');
$ms->execute([$u['id'], $period, $key]);
if ($m = $ms->fetch()) {
    if ($sort === 'kills') {
        $cond = '(total_kills > ? OR (total_kills = ? AND winning_coins > ?))';
        $args = [$m['total_kills'], $m['total_kills'], $m['winning_coins']];
    } else {
        $cond = '(winning_coins > ? OR (winning_coins = ? AND total_kills > ?))';
        $args = [$m['winning_coins'], $m['winning_coins'], $m['total_kills']];
    }
    $rq = $pdo->prepare("SELECT COUNT(*) + 1 FROM leaderboard_stats l JOIN users u ON u.id = l.user_id AND u.status = 'active'
                         WHERE l.period_type = ? AND l.period_key = ? AND $cond");
    $rq->execute(array_merge([$period, $key], $args));
    $me = ['rank' => (int)$rq->fetchColumn(), 'winning_coins' => (float)$m['winning_coins'], 'total_kills' => (int)$m['total_kills'],
           'matches_played' => (int)$m['matches_played'], 'matches_won' => (int)$m['matches_won']];
}
json_ok(['period' => $period, 'sort' => $sort, 'period_key' => $key, 'items' => $items, 'me' => $me]);
