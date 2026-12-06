<?php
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

$sql = "SELECT m.id, m.match_code, m.name, m.image_path, m.start_at, m.entry_fee, m.prize_pool, m.status,
               m.max_slots, m.joined_count, m.results_approved, t.name AS tournament_name, t.image_path AS t_image,
               p.in_game_name, p.slot_number,
               r.position AS res_position, r.kills AS res_kills, r.total_reward AS res_reward
        FROM tournament_participants p
        JOIN matches m ON m.id = p.match_id
        JOIN tournaments t ON t.id = m.tournament_id
        LEFT JOIN match_results r ON r.match_id = m.id AND r.user_id = p.user_id
        WHERE p.user_id = ? AND p.status IN ('joined','refunded') AND " . $tabs[$tab] .
       " ORDER BY m.start_at " . ($tab === 'completed' ? 'DESC' : 'ASC') .
       " LIMIT " . ($limit + 1) . " OFFSET " . $offset;
$st = db()->prepare($sql);
$st->execute([$u['id']]);
$rows = $st->fetchAll();
$hasMore = count($rows) > $limit;

$items = array_map(function ($r) {
    $item = [
        'match_id' => (int)$r['id'], 'match_code' => $r['match_code'], 'name' => $r['name'],
        'tournament_name' => $r['tournament_name'], 'image_url' => file_url($r['image_path'] ?: $r['t_image']),
        'start_at' => iso_date($r['start_at']), 'entry_fee' => (float)$r['entry_fee'],
        'prize_pool' => (float)$r['prize_pool'], 'status' => $r['status'],
        'joined_count' => (int)$r['joined_count'], 'max_slots' => (int)$r['max_slots'],
        'in_game_name' => $r['in_game_name'], 'slot' => (int)$r['slot_number'], 'result' => null,
    ];
    if ($r['status'] === 'completed' && (int)$r['results_approved'] === 1 && $r['res_kills'] !== null) {
        $item['result'] = [
            'position' => $r['res_position'] !== null ? (int)$r['res_position'] : null,
            'kills' => (int)$r['res_kills'], 'reward' => (float)$r['res_reward'],
        ];
    }
    return $item;
}, array_slice($rows, 0, $limit));

json_ok(['tab' => $tab, 'items' => $items, 'page' => $page, 'has_more' => $hasMore]);
