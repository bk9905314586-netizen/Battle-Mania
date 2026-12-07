<?php
// All matches of a tab (upcoming / ongoing / completed). scope=mine -> only matches I joined, scope=all -> every match.
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
[$page, $limit, $offset] = page_params();

$tabs = [
    'upcoming'  => "m.status = 'upcoming'",
    'ongoing'   => "m.status IN ('ongoing','result_pending')",
    'completed' => "m.status IN ('completed','cancelled')",
];
$tab = $_GET['tab'] ?? 'upcoming';
if (!isset($tabs[$tab])) json_error('Invalid tab', 422, 'validation_error');
$scope = ($_GET['scope'] ?? 'mine') === 'all' ? 'all' : 'mine';
$join = $scope === 'mine' ? 'JOIN' : 'LEFT JOIN';

$sql = "SELECT m.id, m.match_code, m.name, m.image_path, m.start_at, m.entry_fee, m.per_kill_reward, m.prize_pool, m.status,
               m.max_slots, m.joined_count, m.results_approved, m.live_url, m.room_id, m.room_password, m.room_release_at,
               t.id AS tid, t.name AS tournament_name, t.image_path AS t_image,
               p.status AS pstatus, p.in_game_name, p.slot_number,
               r.position AS res_position, r.kills AS res_kills, r.total_reward AS res_reward
        FROM matches m
        JOIN tournaments t ON t.id = m.tournament_id AND t.status <> 'draft'
        $join tournament_participants p ON p.match_id = m.id AND p.user_id = ? AND p.status IN ('joined','refunded')
        LEFT JOIN match_results r ON r.match_id = m.id AND r.user_id = ?
        WHERE " . $tabs[$tab] .
       " ORDER BY m.start_at " . ($tab === 'completed' ? 'DESC' : 'ASC') .
       " LIMIT " . ($limit + 1) . " OFFSET " . $offset;
$st = db()->prepare($sql);
$st->execute([$u['id'], $u['id']]);
$rows = $st->fetchAll();
$hasMore = count($rows) > $limit;

$items = array_map(function ($r) {
    $joined = $r['pstatus'] === 'joined';
    $item = [
        'id' => (int)$r['id'], 'match_code' => $r['match_code'], 'name' => $r['name'], 'tournament_id' => (int)$r['tid'],
        'tournament_name' => $r['tournament_name'], 'image_url' => file_url($r['image_path'] ?: $r['t_image']),
        'start_at' => iso_date($r['start_at']), 'status' => $r['status'],
        'entry_fee' => (float)$r['entry_fee'], 'per_kill_reward' => (float)$r['per_kill_reward'], 'prize_pool' => (float)$r['prize_pool'],
        'max_slots' => (int)$r['max_slots'], 'joined_count' => (int)$r['joined_count'],
        'available_slots' => max(0, (int)$r['max_slots'] - (int)$r['joined_count']),
        'is_joined' => $joined, 'refunded' => $r['pstatus'] === 'refunded',
        'in_game_name' => $r['in_game_name'], 'slot' => $r['slot_number'] !== null ? (int)$r['slot_number'] : null,
        'live_url' => $r['live_url'] ?: null, 'result' => null,
    ] + room_info($r, $joined);
    if ($joined && $r['status'] === 'completed' && (int)$r['results_approved'] === 1 && $r['res_kills'] !== null) {
        $item['result'] = ['position' => $r['res_position'] !== null ? (int)$r['res_position'] : null, 'kills' => (int)$r['res_kills'], 'reward' => (float)$r['res_reward']];
    }
    return $item;
}, array_slice($rows, 0, $limit));

json_ok(['tab' => $tab, 'scope' => $scope, 'items' => $items, 'page' => $page, 'has_more' => $hasMore]);
