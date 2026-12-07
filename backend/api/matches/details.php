<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
$id = (int)($_GET['id'] ?? 0);
$pdo = db();

$st = $pdo->prepare(
    "SELECT m.*, t.name AS tournament_name, t.game_mode, t.image_path AS t_image
     FROM matches m JOIN tournaments t ON t.id = m.tournament_id
     WHERE m.id = ? AND t.status <> 'draft'"
);
$st->execute([$id]);
$m = $st->fetch();
if (!$m) json_error('Match not found', 404, 'not_found');

$ps = $pdo->prepare('SELECT * FROM tournament_participants WHERE match_id = ? AND user_id = ?');
$ps->execute([$id, $u['id']]);
$mine = $ps->fetch();

// Room ID / password only for joined players, and only after the admin's release time
$room = room_info($m, (bool)$mine);
$roomVisible = $room['room_visible'];

$pr = $pdo->prepare('SELECT position, reward, label FROM match_prizes WHERE match_id = ? ORDER BY position');
$pr->execute([$id]);
$prizes = array_map(fn($p) => ['position' => (int)$p['position'], 'reward' => (float)$p['reward'], 'label' => $p['label']], $pr->fetchAll());

$pl = $pdo->prepare(
    "SELECT p.slot_number, p.in_game_name, u.username, pr.avatar_path
     FROM tournament_participants p JOIN users u ON u.id = p.user_id
     LEFT JOIN user_profiles pr ON pr.user_id = u.id
     WHERE p.match_id = ? AND p.status = 'joined' ORDER BY p.slot_number LIMIT 200"
);
$pl->execute([$id]);
$players = array_map(fn($p) => [
    'slot' => (int)$p['slot_number'], 'in_game_name' => $p['in_game_name'],
    'username' => $p['username'], 'avatar_url' => avatar_url($p['avatar_path']),
], $pl->fetchAll());

$result = null;
if ($mine && $m['results_approved']) {
    $rs = $pdo->prepare('SELECT position, kills, position_reward, kill_reward, bonus_reward, total_reward FROM match_results WHERE match_id = ? AND user_id = ?');
    $rs->execute([$id, $u['id']]);
    if ($r = $rs->fetch()) $result = [
        'position' => $r['position'] !== null ? (int)$r['position'] : null, 'kills' => (int)$r['kills'],
        'position_reward' => (float)$r['position_reward'], 'kill_reward' => (float)$r['kill_reward'],
        'bonus_reward' => (float)$r['bonus_reward'], 'total_reward' => (float)$r['total_reward'],
    ];
}

$winners = [];
if ((int)$m['results_approved'] === 1) {
    $wq = $pdo->prepare("SELECT r.position, r.kills, r.total_reward, u.username, p.in_game_name
                         FROM match_results r JOIN users u ON u.id = r.user_id
                         LEFT JOIN tournament_participants p ON p.match_id = r.match_id AND p.user_id = r.user_id
                         WHERE r.match_id = ? AND r.reward_credited = 1 AND r.total_reward > 0
                         ORDER BY r.position IS NULL, r.position, r.total_reward DESC LIMIT 50");
    $wq->execute([$id]);
    $winners = array_map(fn($w) => ['position' => $w['position'] !== null ? (int)$w['position'] : null, 'kills' => (int)$w['kills'],
        'reward' => (float)$w['total_reward'], 'username' => $w['username'], 'in_game_name' => $w['in_game_name']], $wq->fetchAll());
}

json_ok(['match' => [
    'id' => (int)$m['id'], 'match_code' => $m['match_code'], 'name' => $m['name'],
    'tournament_id' => (int)$m['tournament_id'], 'tournament_name' => $m['tournament_name'], 'game_mode' => $m['game_mode'],
    'image_url' => file_url($m['image_path'] ?: $m['t_image']),
    'start_at' => iso_date($m['start_at']), 'status' => $m['status'],
    'max_slots' => (int)$m['max_slots'], 'joined_count' => (int)$m['joined_count'],
    'available_slots' => max(0, (int)$m['max_slots'] - (int)$m['joined_count']),
    'entry_fee' => (float)$m['entry_fee'], 'per_kill_reward' => (float)$m['per_kill_reward'],
    'prize_pool' => (float)$m['prize_pool'], 'rules' => $m['rules'],
    'is_joined' => (bool)$mine, 'my_slot' => $mine ? (int)$mine['slot_number'] : null,
    'room_visible' => (bool)$roomVisible,
    'room_release_at' => iso_date($m['room_release_at']),
    'room_id' => $roomVisible ? $m['room_id'] : null,
    'room_password' => $roomVisible ? $m['room_password'] : null,
    'live_url' => $m['live_url'] ?: null, 'prize_details' => $m['prize_details'] ?: null, 'results_approved' => (bool)$m['results_approved'],
    'winners' => $winners,
    'prizes' => $prizes, 'players' => $players, 'my_result' => $result,
]]);
