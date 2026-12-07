<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['manager']);
$id = (int)($_GET['id'] ?? 0);
$pdo = db();
$m = row('SELECT m.*, t.name AS tname FROM matches m JOIN tournaments t ON t.id = m.tournament_id WHERE m.id = ?', [$id]);
if (!$m) { http_response_code(404); exit('Match not found'); }
$locked = in_array($m['status'], ['completed', 'cancelled'], true) || (int)$m['results_approved'] === 1;

function parse_prizes(string $text): array {
    $out = [];
    foreach (preg_split('/\R/', trim($text)) as $line) {
        if (trim($line) === '') continue;
        if (!preg_match('/^\s*(\d{1,3})\s*[=:,]\s*(\d+(?:\.\d{1,2})?)\s*(?:[,|]\s*(.{0,60}))?$/', $line, $mm)) throw new RuntimeException('Wrong prize line: "' . $line . '". Use  1=500  (position=coins)');
        $pos = (int)$mm[1];
        if ($pos < 1 || isset($out[$pos])) throw new RuntimeException('Position ' . $pos . ' is invalid or repeated');
        $out[$pos] = [$mm[2], trim($mm[3] ?? '')];
    }
    return $out;
}
function push_each(array $paid, string $title, string $tpl): void {
    @set_time_limit(120);
    foreach ($paid as $uid => $amt) { try { push_to_users([(int)$uid], $title, str_replace('{amt}', (string)$amt, $tpl)); } catch (Throwable $e) { error_log('push: ' . $e->getMessage()); } }
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 30);
    try {
        if ($act === 'save_details') {
            if ($locked) throw new RuntimeException('This match is finished and cannot be edited');
            $name = post_str('name', 150); $code = strtoupper(preg_replace('/[^A-Za-z0-9\-]/', '', post_str('match_code', 20)));
            $start = ist_input_to_utc(post_str('start_at', 30)); $slots = post_int('max_slots'); $fee = post_num('entry_fee');
            $status = post_str('status', 20); $release = ist_input_to_utc(post_str('room_release_at', 30)); $err = null;
            $img = admin_upload('image', 'matches', $err);
            if ($err) throw new RuntimeException($err);
            if ($name === '' || $code === '' || !$start) throw new RuntimeException('Name, Match ID and start time are required');
            if ($slots < max(1, (int)$m['joined_count'])) throw new RuntimeException('Slots cannot be lower than players already joined (' . (int)$m['joined_count'] . ')');
            if ((int)$m['joined_count'] > 0 && to_cents($fee) !== to_cents($m['entry_fee'])) throw new RuntimeException('Entry fee cannot change after players have joined');
            if (!in_array($status, ['upcoming', 'ongoing', 'result_pending'], true)) throw new RuntimeException('Invalid status');
            $pdo->prepare('UPDATE matches SET name=?, match_code=?, start_at=?, max_slots=?, entry_fee=?, per_kill_reward=?, prize_pool=?, rules=?, live_url=?, prize_details=?, room_id=?, room_password=?, room_release_at=?, status=?, image_path=COALESCE(?, image_path) WHERE id=?')
                ->execute([$name, $code, $start, $slots, $fee, post_num('per_kill_reward'), post_num('prize_pool'), mb_substr((string)($_POST['rules'] ?? ''), 0, 5000) ?: null,
                           post_str('live_url', 500) ?: null, mb_substr((string)($_POST['prize_details'] ?? ''), 0, 5000) ?: null, post_str('room_id', 50) ?: null, post_str('room_password', 50) ?: null, $release, $status, $img, $id]);
            if ($img) delete_upload($m['image_path']);
            admin_log('match.update', 'match', $id); flash('Match saved');
        } elseif ($act === 'save_prizes') {
            if ($locked) throw new RuntimeException('Prizes cannot change after the match is finished');
            $pr = parse_prizes((string)($_POST['prizes'] ?? ''));
            $pdo->beginTransaction();
            $pdo->prepare('DELETE FROM match_prizes WHERE match_id = ?')->execute([$id]);
            $ins = $pdo->prepare('INSERT INTO match_prizes (match_id, position, reward, label) VALUES (?,?,?,?)');
            foreach ($pr as $pos => [$rw, $lb]) $ins->execute([$id, $pos, $rw, $lb ?: null]);
            $pdo->commit(); admin_log('match.prizes', 'match', $id); flash('Prize distribution saved');
        } elseif ($act === 'save_results') {
            if ($locked) throw new RuntimeException('Results are already final');
            $prizes = prize_map($pdo, $id); $perKill = to_cents($m['per_kill_reward']);
            $pos = $_POST['pos'] ?? []; $kills = $_POST['kills'] ?? []; $bonus = $_POST['bonus'] ?? [];
            $pdo->beginTransaction();
            $up = $pdo->prepare('INSERT INTO match_results (match_id, user_id, position, kills, position_reward, kill_reward, bonus_reward, total_reward) VALUES (?,?,?,?,?,?,?,?)
                                 ON DUPLICATE KEY UPDATE position=VALUES(position), kills=VALUES(kills), position_reward=VALUES(position_reward), kill_reward=VALUES(kill_reward), bonus_reward=VALUES(bonus_reward), total_reward=VALUES(total_reward)');
            foreach (rows("SELECT user_id FROM tournament_participants WHERE match_id = ? AND status = 'joined'", [$id]) as $p) {
                $uid = (int)$p['user_id'];
                $ps = isset($pos[$uid]) && $pos[$uid] !== '' ? (int)$pos[$uid] : null;
                $ks = max(0, (int)($kills[$uid] ?? 0)); $bn = max(0, round((float)($bonus[$uid] ?? 0), 2));
                if ($ps !== null && $ps < 1) throw new RuntimeException('Position must be 1 or more');
                [$a, $b, $c, $tot] = reward_parts($prizes, $perKill, $ps, $ks, to_cents($bn));
                $up->execute([$id, $uid, $ps, $ks, fmt_cents($a), fmt_cents($b), fmt_cents($c), fmt_cents($tot)]);
            }
            $pdo->commit(); admin_log('match.results_saved', 'match', $id); flash('Results saved (not paid yet). Check the payout total, then press Approve & Pay.');
        } elseif ($act === 'approve') {
            $paid = match_approve_results($pdo, $id, $adm['id']);
            admin_log('match.results_approved', 'match', $id, ['winners' => count($paid)]);
            flash('Results approved. Rewards paid to ' . count($paid) . ' player(s).');
            push_each($paid, 'You won!', 'You won {amt} coins in ' . $m['name'] . '.');
        } elseif ($act === 'cancel') {
            $users = match_cancel_refund($pdo, $id, $adm['id']);
            admin_log('match.cancelled', 'match', $id, ['refunded' => count($users)]);
            flash('Match cancelled. Entry fees refunded to ' . count($users) . ' player(s).');
            push_each(array_fill_keys($users, ''), 'Match cancelled', 'Your entry fee for ' . $m['name'] . ' was refunded.');
        }
    } catch (RuntimeException $e) { if ($pdo->inTransaction()) $pdo->rollBack(); flash($e->getMessage(), 'err'); }
    catch (WalletException $e) { if ($pdo->inTransaction()) $pdo->rollBack(); flash('Wallet error: ' . $e->errCode, 'err'); }
    catch (PDOException $e) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        if ((int)($e->errorInfo[1] ?? 0) === 1062) flash('This Match ID is already used by another match', 'err'); else throw $e;
    }
    redirect('match.php?id=' . $id);
}

$prizeRows = rows('SELECT position, reward, label FROM match_prizes WHERE match_id = ? ORDER BY position', [$id]);
$prizeText = implode("\n", array_map(fn($p) => $p['position'] . '=' . $p['reward'] . ($p['label'] ? ',' . $p['label'] : ''), $prizeRows));
$players = rows("SELECT p.user_id, p.slot_number, p.in_game_name, p.entry_fee_paid, p.status, u.username, u.player_id, r.position, r.kills, r.bonus_reward, r.total_reward
                 FROM tournament_participants p JOIN users u ON u.id = p.user_id LEFT JOIN match_results r ON r.match_id = p.match_id AND r.user_id = p.user_id
                 WHERE p.match_id = ? ORDER BY p.slot_number", [$id]);

page_head('Match: ' . $m['name']);
echo '<p><a href="matches.php?tournament_id=' . (int)$m['tournament_id'] . '">&larr; ' . h($m['tname']) . '</a> &nbsp; ' . badge($m['status']) . ' &nbsp; <span class="muted">' . (int)$m['joined_count'] . '/' . (int)$m['max_slots'] . ' joined</span></p>';

$dis = $locked ? 'disabled' : '';
echo '<div class="card"><h3>Match details & room</h3><form method="post" enctype="multipart/form-data">' . csrf_field() . '<input type="hidden" name="action" value="save_details"><fieldset ' . $dis . ' style="border:0;padding:0;margin:0"><div class="cols">' .
     f_input('Match name', 'name', $m['name'], 'text', 'required') . f_input('Match ID', 'match_code', $m['match_code'], 'text', 'required') . f_input('Start (IST)', 'start_at', utc_to_ist_input($m['start_at']), 'datetime-local', 'required') .
     f_input('Max slots', 'max_slots', $m['max_slots'], 'number', 'min="1"') . f_input('Entry fee', 'entry_fee', $m['entry_fee'], 'number', 'step="0.01" min="0"') .
     f_input('Per-kill reward', 'per_kill_reward', $m['per_kill_reward'], 'number', 'step="0.01" min="0"') . f_input('Prize pool', 'prize_pool', $m['prize_pool'], 'number', 'step="0.01" min="0"') .
     f_input('Room ID', 'room_id', $m['room_id']) . f_input('Room password', 'room_password', $m['room_password']) .
     f_input('Show room details to players at (IST) - leave EMPTY to show right away', 'room_release_at', utc_to_ist_input($m['room_release_at']), 'datetime-local') .
     f_select('Status', 'status', ['upcoming' => 'Upcoming (players can join)', 'ongoing' => 'Ongoing (joining closed)', 'result_pending' => 'Result pending'], $m['status']) .
     f_input('Image (optional)', 'image', '', 'file', 'accept="image/*"') . '</div>' . f_text('Match rules', 'rules', $m['rules'], 3) . f_input('Live stream link (YouTube etc.)', 'live_url', $m['live_url'], 'url') . f_text('Winner / prize details shown to players (example: Booyah 100 coins + 5 coins per kill)', 'prize_details', $m['prize_details'], 4) . '<button class="btn">Save</button></fieldset></form></div>';

echo '<div class="card"><h3>Prize distribution</h3><p class="muted">One line per position: <b>position=coins</b> (optional label). Example: 1=500, 2=300, 3=100. Reward is paid <b>per player</b> at that position.</p>' .
     '<form method="post">' . csrf_field() . '<input type="hidden" name="action" value="save_prizes"><fieldset ' . $dis . ' style="border:0;padding:0;margin:0">' . f_text('Prizes', 'prizes', $prizeText, 6) . '<button class="btn">Save prizes</button></fieldset></form></div>';

echo '<div class="card"><h3>Players & results (' . count($players) . ')</h3>';
if (!$players) echo '<p class="muted">Nobody has joined yet.</p>';
else {
    $prizes = prize_map($pdo, $id); $perKill = to_cents($m['per_kill_reward']); $sum = 0;
    foreach ($players as $p) if ($p['status'] === 'joined') $sum += reward_parts($prizes, $perKill, $p['position'] !== null ? (int)$p['position'] : null, (int)$p['kills'], to_cents($p['bonus_reward'] ?? 0))[3];
    if (!$locked) echo '<form method="post">' . csrf_field() . '<input type="hidden" name="action" value="save_results">';
    echo '<div class="scroll"><table><tr><th>Slot</th><th>Player ID</th><th>Username</th><th>In-game name</th><th>Fee</th><th>Entry</th><th>Position</th><th>Kills</th><th>Bonus</th><th>Reward</th></tr>';
    foreach ($players as $p) {
        $u = (int)$p['user_id'];
        if ($locked || $p['status'] !== 'joined') $cells = '<td>' . h($p['position']) . '</td><td>' . h($p['kills']) . '</td><td>' . money($p['bonus_reward']) . '</td>';
        else $cells = '<td><input style="width:80px" type="number" min="1" name="pos[' . $u . ']" value="' . h($p['position']) . '"></td><td><input style="width:80px" type="number" min="0" name="kills[' . $u . ']" value="' . h((int)$p['kills']) . '"></td><td><input style="width:90px" type="number" step="0.01" min="0" name="bonus[' . $u . ']" value="' . h($p['bonus_reward'] ?? 0) . '"></td>';
        echo '<tr><td>' . (int)$p['slot_number'] . '</td><td>' . h($p['player_id']) . '</td><td><a href="user_view.php?id=' . $u . '">' . h($p['username']) . '</a> <a class="muted" href="user_view.php?id=' . $u . '">[block/view]</a></td><td>' . h($p['in_game_name']) . '</td><td>' . money($p['entry_fee_paid']) . '</td><td>' . badge($p['status']) . '</td>' . $cells . '<td>' . money($p['total_reward']) . '</td></tr>';
    }
    echo '</table></div>';
    if (!$locked) echo '<p class="muted">Payout if approved now: <b>' . fmt_cents($sum) . '</b> coins (prize pool ' . money($m['prize_pool']) . ')</p><button class="btn ghost">Save results</button></form>' .
        '<form method="post" style="margin-top:10px" data-confirm="Pay all rewards now? This cannot be undone.">' . csrf_field() . '<input type="hidden" name="action" value="approve"><button class="btn ok">Approve results & pay rewards</button></form>';
    else echo '<p class="muted">' . ((int)$m['results_approved'] ? 'Results approved on ' . h(ist_fmt($m['results_approved_at'])) . '. Rewards were paid and the leaderboard updated.' : 'This match is closed.') . '</p>';
}
echo '</div>';

if (!$locked) echo '<div class="card"><h3>Cancel match</h3><p class="muted">Cancels the match and refunds every player\'s entry fee automatically.</p><form method="post" data-confirm="Cancel this match and refund all players?">' . csrf_field() . '<input type="hidden" name="action" value="cancel"><button class="btn bad">Cancel match & refund</button></form></div>';
page_foot();
