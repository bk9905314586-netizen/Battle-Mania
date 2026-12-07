<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
$id = (int)($_GET['id'] ?? 0);

$pdo = db();
$st = $pdo->prepare("SELECT * FROM tournaments WHERE id = ? AND status NOT IN ('draft','cancelled')");
$st->execute([$id]);
$t = $st->fetch();
if (!$t) json_error('Tournament not found', 404, 'not_found');

$ms = $pdo->prepare(
    "SELECT m.id, m.match_code, m.name, m.image_path, m.start_at, m.max_slots, m.joined_count, m.entry_fee,
            m.per_kill_reward, m.prize_pool, m.status, m.live_url, m.room_id, m.room_password, m.room_release_at, (p.id IS NOT NULL) AS is_joined
     FROM matches m
     LEFT JOIN tournament_participants p ON p.match_id = m.id AND p.user_id = ?
     WHERE m.tournament_id = ? AND m.status <> 'cancelled'
     ORDER BY m.start_at ASC"
);
$ms->execute([$u['id'], $id]);
$matches = array_map(fn($m) => [
    'id' => (int)$m['id'], 'match_code' => $m['match_code'], 'name' => $m['name'],
    'image_url' => file_url($m['image_path'] ?: $t['image_path']),
    'start_at' => iso_date($m['start_at']), 'max_slots' => (int)$m['max_slots'],
    'joined_count' => (int)$m['joined_count'], 'available_slots' => max(0, (int)$m['max_slots'] - (int)$m['joined_count']),
    'entry_fee' => (float)$m['entry_fee'], 'per_kill_reward' => (float)$m['per_kill_reward'],
    'prize_pool' => (float)$m['prize_pool'], 'status' => $m['status'], 'is_joined' => (bool)$m['is_joined'],
    'live_url' => $m['live_url'] ?: null,
] + room_info($m, (bool)$m['is_joined']), $ms->fetchAll());

json_ok(['tournament' => [
    'id' => (int)$t['id'], 'name' => $t['name'], 'image_url' => file_url($t['image_path']),
    'game_mode' => $t['game_mode'], 'description' => $t['description'], 'rules' => $t['rules'],
    'total_prize_pool' => (float)$t['total_prize_pool'], 'entry_fee' => (float)$t['entry_fee'],
    'max_players' => (int)$t['max_players'], 'per_kill_reward' => (float)$t['per_kill_reward'],
    'start_at' => iso_date($t['start_at']), 'status' => $t['status'],
], 'matches' => $matches]);
