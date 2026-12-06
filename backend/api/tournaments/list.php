<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
require_user();
[$page, $limit, $offset] = page_params();

// status: upcoming | ongoing | completed  (default: upcoming + ongoing)
$status = $_GET['status'] ?? '';
$args = [];
if (in_array($status, ['upcoming', 'ongoing', 'completed'], true)) { $where = ['t.status = ?']; $args[] = $status; }
else { $where = ["t.status IN ('upcoming','ongoing')"]; }
$cat = (int)($_GET['category_id'] ?? 0);
if ($cat > 0) { $where[] = 't.category_id = ?'; $args[] = $cat; }

$sql = "SELECT t.id, t.category_id, t.name, t.image_path, t.game_mode, t.total_prize_pool, t.entry_fee,
               t.max_players, t.per_kill_reward, t.start_at, t.status,
               (SELECT COUNT(*) FROM matches m WHERE m.tournament_id = t.id AND m.status <> 'cancelled') AS match_count,
               (SELECT COALESCE(SUM(m.max_slots),0)    FROM matches m WHERE m.tournament_id = t.id AND m.status <> 'cancelled') AS total_slots,
               (SELECT COALESCE(SUM(m.joined_count),0) FROM matches m WHERE m.tournament_id = t.id AND m.status <> 'cancelled') AS joined_slots
        FROM tournaments t WHERE " . implode(' AND ', $where) .
       " ORDER BY t.start_at " . ($status === 'completed' ? 'DESC' : 'ASC') .
       " LIMIT " . ($limit + 1) . " OFFSET " . $offset;
$st = db()->prepare($sql);
$st->execute($args);
$rows = $st->fetchAll();
$hasMore = count($rows) > $limit;
$items = array_map(fn($r) => [
    'id' => (int)$r['id'], 'category_id' => (int)$r['category_id'], 'name' => $r['name'],
    'image_url' => file_url($r['image_path']), 'game_mode' => $r['game_mode'],
    'total_prize_pool' => (float)$r['total_prize_pool'], 'entry_fee' => (float)$r['entry_fee'],
    'max_players' => (int)$r['max_players'], 'per_kill_reward' => (float)$r['per_kill_reward'],
    'start_at' => iso_date($r['start_at']), 'status' => $r['status'],
    'match_count' => (int)$r['match_count'], 'total_slots' => (int)$r['total_slots'], 'joined_slots' => (int)$r['joined_slots'],
], array_slice($rows, 0, $limit));
json_ok(['items' => $items, 'page' => $page, 'has_more' => $hasMore]);
