<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['manager']);
$edit = (int)($_GET['edit'] ?? 0);
$modes = ['solo' => 'Solo', 'duo' => 'Duo', 'squad' => 'Squad', 'clash_squad' => 'Clash Squad', 'lone_wolf' => 'Lone Wolf', 'custom' => 'Custom'];
$statuses = ['draft' => 'Draft (hidden)', 'upcoming' => 'Upcoming', 'ongoing' => 'Ongoing', 'completed' => 'Completed', 'cancelled' => 'Cancelled'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    if ($act === 'save') {
        $f = [post_int('category_id'), post_str('name', 150), post_str('game_mode', 20), $_POST['description'] ?? '', $_POST['rules'] ?? '', post_num('total_prize_pool'),
              post_num('entry_fee'), max(1, post_int('max_players')), post_num('per_kill_reward'), ist_input_to_utc(post_str('start_at', 30)), post_str('status', 20)];
        $err = null; $img = admin_upload('image', 'tournaments', $err);
        if (!$f[0] || !scalar('SELECT 1 FROM categories WHERE id = ?', [$f[0]])) flash('Choose a category', 'err');
        elseif ($f[1] === '') flash('Tournament name is required', 'err');
        elseif (!isset($modes[$f[2]]) || !isset($statuses[$f[10]])) flash('Invalid mode or status', 'err');
        elseif (!$f[9]) flash('Enter a valid start date and time', 'err');
        elseif ($f[5] < 0 || $f[6] < 0 || $f[8] < 0) flash('Amounts cannot be negative', 'err');
        elseif ($err) flash($err, 'err');
        else {
            $f[3] = mb_substr((string)$f[3], 0, 5000); $f[4] = mb_substr((string)$f[4], 0, 5000);
            if ($id) {
                $old = scalar('SELECT image_path FROM tournaments WHERE id = ?', [$id]);
                db()->prepare('UPDATE tournaments SET category_id=?, name=?, game_mode=?, description=?, rules=?, total_prize_pool=?, entry_fee=?, max_players=?, per_kill_reward=?, start_at=?, status=?, image_path=COALESCE(?, image_path) WHERE id=?')
                    ->execute(array_merge($f, [$img, $id]));
                if ($img) delete_upload($old);
            } else {
                db()->prepare('INSERT INTO tournaments (category_id, name, game_mode, description, rules, total_prize_pool, entry_fee, max_players, per_kill_reward, start_at, status, image_path, created_by) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)')
                    ->execute(array_merge($f, [$img, $adm['id']]));
                $id = (int)db()->lastInsertId();
            }
            admin_log('tournament.save', 'tournament', $id); flash('Tournament saved. Now add its matches.');
            redirect('matches.php?tournament_id=' . $id);
        }
        redirect('tournaments.php' . ($id ? '?edit=' . $id : ''));
    } elseif ($act === 'delete') {
        if ((int)scalar('SELECT COUNT(*) FROM tournament_participants p JOIN matches m ON m.id = p.match_id WHERE m.tournament_id = ?', [$id]) > 0)
            flash('Players have joined this tournament. Cancel its matches (refunds entry fees) and set status to Cancelled instead of deleting.', 'err');
        else {
            delete_upload(scalar('SELECT image_path FROM tournaments WHERE id = ?', [$id]));
            db()->prepare('DELETE FROM tournaments WHERE id = ?')->execute([$id]); admin_log('tournament.delete', 'tournament', $id); flash('Tournament deleted');
        }
    }
    redirect('tournaments.php');
}

$t = $edit ? row('SELECT * FROM tournaments WHERE id = ?', [$edit]) : null;
$cats = [];
foreach (rows('SELECT id, name FROM categories ORDER BY sort_order, id') as $c) $cats[$c['id']] = $c['name'];
page_head('Tournaments');
if (!$cats) echo '<div class="flash err">Create a category first (Categories page).</div>';
echo '<div class="card"><h3>' . ($t ? 'Edit tournament' : 'Create tournament') . '</h3><form method="post" enctype="multipart/form-data">' . csrf_field() . '<input type="hidden" name="action" value="save"><input type="hidden" name="id" value="' . (int)($t['id'] ?? 0) . '"><div class="cols">' .
     f_select('Category', 'category_id', $cats, $t['category_id'] ?? '') . f_input('Name', 'name', $t['name'] ?? '', 'text', 'required') . f_select('Game mode', 'game_mode', $modes, $t['game_mode'] ?? 'solo') .
     f_input('Start date & time (IST)', 'start_at', utc_to_ist_input($t['start_at'] ?? null), 'datetime-local', 'required') . f_input('Total prize pool (coins)', 'total_prize_pool', $t['total_prize_pool'] ?? 0, 'number', 'step="0.01" min="0"') .
     f_input('Entry fee (coins)', 'entry_fee', $t['entry_fee'] ?? 0, 'number', 'step="0.01" min="0"') . f_input('Max players', 'max_players', $t['max_players'] ?? 48, 'number', 'min="1"') .
     f_input('Per-kill reward (coins)', 'per_kill_reward', $t['per_kill_reward'] ?? 0, 'number', 'step="0.01" min="0"') . f_select('Status', 'status', $statuses, $t['status'] ?? 'draft') .
     f_input('Image (JPG/PNG/WEBP, max 5 MB)', 'image', '', 'file', 'accept="image/*"') . '</div>' . f_text('Description', 'description', $t['description'] ?? '', 3) . f_text('Rules', 'rules', $t['rules'] ?? '', 4) .
     '<button class="btn">Save</button> ' . ($t ? '<a class="btn ghost" href="tournaments.php">Cancel</a>' : '') . '</form></div>';

$page = cur_page(); $per = 25; $total = (int)scalar('SELECT COUNT(*) FROM tournaments');
echo '<div class="card scroll"><table><tr><th>Image</th><th>Name</th><th>Category</th><th>Mode</th><th>Start (IST)</th><th>Fee</th><th>Prize</th><th>Matches</th><th>Status</th><th></th></tr>';
foreach (rows('SELECT t.*, c.name AS cname, (SELECT COUNT(*) FROM matches m WHERE m.tournament_id = t.id) AS mc FROM tournaments t LEFT JOIN categories c ON c.id = t.category_id ORDER BY t.id DESC LIMIT ' . $per . ' OFFSET ' . (($page - 1) * $per)) as $r)
    echo '<tr><td>' . ($r['image_path'] ? '<img class="thumb" src="' . h(file_url($r['image_path'])) . '" alt="">' : '') . '</td><td>' . h($r['name']) . '</td><td>' . h($r['cname']) . '</td><td>' . h($r['game_mode']) . '</td><td>' . h(ist_fmt($r['start_at'])) .
         '</td><td>' . money($r['entry_fee']) . '</td><td>' . money($r['total_prize_pool']) . '</td><td>' . (int)$r['mc'] . '</td><td>' . badge($r['status']) . '</td><td class="row"><a class="btn sm" href="matches.php?tournament_id=' . (int)$r['id'] . '">Matches</a>' .
         '<a class="btn sm ghost" href="?edit=' . (int)$r['id'] . '">Edit</a><form method="post" class="inline" data-confirm="Delete this tournament?">' . csrf_field() . '<input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="' . (int)$r['id'] . '"><button class="btn sm bad">Delete</button></form></td></tr>';
echo '</table></div>' . pager($total, $per, $page);
page_foot();
