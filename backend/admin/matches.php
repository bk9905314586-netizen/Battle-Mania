<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['manager']);
$tid = (int)($_GET['tournament_id'] ?? 0);
$t = row('SELECT * FROM tournaments WHERE id = ?', [$tid]);
if (!$t) { http_response_code(404); exit('Tournament not found'); }

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $name = post_str('name', 150); $code = strtoupper(preg_replace('/[^A-Za-z0-9\-]/', '', post_str('match_code', 20)));
    $start = ist_input_to_utc(post_str('start_at', 30)); $slots = post_int('max_slots');
    $fee = post_num('entry_fee'); $kill = post_num('per_kill_reward'); $pool = post_num('prize_pool');
    if ($name === '' || !$start || $slots < 1 || $fee < 0 || $kill < 0 || $pool < 0) { flash('Fill the match name, a valid start time and slots', 'err'); redirect('matches.php?tournament_id=' . $tid); }
    if ($code === '') $code = 'BM' . random_int(100000, 999999);
    try {
        db()->prepare('INSERT INTO matches (match_code, tournament_id, name, start_at, max_slots, entry_fee, per_kill_reward, prize_pool, rules) VALUES (?,?,?,?,?,?,?,?,?)')
            ->execute([$code, $tid, $name, $start, $slots, $fee, $kill, $pool, mb_substr((string)($_POST['rules'] ?? ''), 0, 5000) ?: null]);
    } catch (PDOException $e) {
        if ((int)($e->errorInfo[1] ?? 0) === 1062) { flash('This Match ID is already used. Leave it blank to auto-generate.', 'err'); redirect('matches.php?tournament_id=' . $tid); }
        throw $e;
    }
    $mid = (int)db()->lastInsertId();
    admin_log('match.create', 'match', $mid);
    flash('Match created. Set room details and prizes here.');
    redirect('match.php?id=' . $mid);
}

page_head('Matches: ' . $t['name']);
echo '<p><a href="tournaments.php">&larr; Tournaments</a></p><div class="card"><h3>Add match</h3><form method="post">' . csrf_field() . '<div class="cols">' .
     f_input('Match name', 'name', '', 'text', 'required') . f_input('Match ID (blank = auto)', 'match_code') . f_input('Start (IST)', 'start_at', utc_to_ist_input($t['start_at']), 'datetime-local', 'required') .
     f_input('Max slots', 'max_slots', $t['max_players'], 'number', 'min="1" required') . f_input('Entry fee', 'entry_fee', $t['entry_fee'], 'number', 'step="0.01" min="0"') .
     f_input('Per-kill reward', 'per_kill_reward', $t['per_kill_reward'], 'number', 'step="0.01" min="0"') . f_input('Prize pool', 'prize_pool', $t['total_prize_pool'], 'number', 'step="0.01" min="0"') .
     '</div>' . f_text('Match rules', 'rules', $t['rules'], 3) . '<button class="btn">Create match</button></form></div>';
echo '<div class="card scroll"><table><tr><th>Match ID</th><th>Name</th><th>Start (IST)</th><th>Slots</th><th>Fee</th><th>Prize</th><th>Status</th><th></th></tr>';
foreach (rows('SELECT * FROM matches WHERE tournament_id = ? ORDER BY start_at', [$tid]) as $m)
    echo '<tr><td>' . h($m['match_code']) . '</td><td>' . h($m['name']) . '</td><td>' . h(ist_fmt($m['start_at'])) . '</td><td>' . (int)$m['joined_count'] . '/' . (int)$m['max_slots'] . '</td><td>' . money($m['entry_fee']) . '</td><td>' . money($m['prize_pool']) .
         '</td><td>' . badge($m['status']) . '</td><td><a class="btn sm" href="match.php?id=' . (int)$m['id'] . '">Manage</a></td></tr>';
echo '</table></div>';
page_foot();
