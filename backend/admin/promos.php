<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['manager']);
$edit = (int)($_GET['edit'] ?? 0);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    if ($act === 'save') {
        $code = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', post_str('code', 30))); $bonus = post_num('bonus_coins');
        $exp = ist_input_to_utc(post_str('expires_at', 30)); $gl = post_str('global_limit', 10); $pu = max(1, post_int('per_user_limit'));
        $active = isset($_POST['is_active']) ? 1 : 0;
        if (strlen($code) < 3) flash('Promo code must be at least 3 letters/numbers', 'err');
        elseif ($bonus <= 0) flash('Bonus coins must be more than 0', 'err');
        else {
            $glv = $gl === '' ? null : max(1, (int)$gl);
            try {
                if ($id) db()->prepare('UPDATE promo_codes SET code=?, bonus_coins=?, expires_at=?, global_limit=?, per_user_limit=?, is_active=? WHERE id=?')->execute([$code, $bonus, $exp, $glv, $pu, $active, $id]);
                else db()->prepare('INSERT INTO promo_codes (code, bonus_coins, expires_at, global_limit, per_user_limit, is_active) VALUES (?,?,?,?,?,?)')->execute([$code, $bonus, $exp, $glv, $pu, $active]);
                admin_log('promo.save', 'promo', $id ?: (int)db()->lastInsertId(), ['code' => $code]); flash('Promo code saved');
            } catch (PDOException $e) { if ((int)($e->errorInfo[1] ?? 0) === 1062) flash('This promo code already exists', 'err'); else throw $e; }
        }
    } elseif ($act === 'toggle') {
        db()->prepare('UPDATE promo_codes SET is_active = 1 - is_active WHERE id = ?')->execute([$id]); flash('Updated');
    } elseif ($act === 'delete') {
        if ((int)scalar('SELECT COUNT(*) FROM promo_code_usage WHERE promo_id = ?', [$id]) > 0) flash('This code has been used. Deactivate it instead.', 'err');
        else { db()->prepare('DELETE FROM promo_codes WHERE id = ?')->execute([$id]); flash('Deleted'); }
    }
    redirect('promos.php');
}

$p = $edit ? row('SELECT * FROM promo_codes WHERE id = ?', [$edit]) : null;
page_head('Promo Codes');
echo '<div class="card"><h3>' . ($p ? 'Edit promo code' : 'Create promo code') . '</h3><form method="post">' . csrf_field() . '<input type="hidden" name="action" value="save"><input type="hidden" name="id" value="' . (int)($p['id'] ?? 0) . '"><div class="cols">' .
     f_input('Code', 'code', $p['code'] ?? '', 'text', 'required') . f_input('Bonus coins', 'bonus_coins', $p['bonus_coins'] ?? '', 'number', 'step="0.01" min="0.01" required') .
     f_input('Expires (IST, optional)', 'expires_at', utc_to_ist_input($p['expires_at'] ?? null), 'datetime-local') . f_input('Total uses allowed (blank = unlimited)', 'global_limit', $p['global_limit'] ?? '', 'number', 'min="1"') .
     f_input('Uses per user', 'per_user_limit', $p['per_user_limit'] ?? 1, 'number', 'min="1"') . '</div><label><input type="checkbox" name="is_active" value="1" ' . (!$p || $p['is_active'] ? 'checked' : '') . '> Active</label>' .
     '<button class="btn">Save</button> ' . ($p ? '<a class="btn ghost" href="promos.php">Cancel</a>' : '') . '</form></div>';
echo '<div class="card scroll"><table><tr><th>Code</th><th>Bonus</th><th>Expires (IST)</th><th>Used / limit</th><th>Per user</th><th>Status</th><th></th></tr>';
foreach (rows('SELECT * FROM promo_codes ORDER BY id DESC') as $r)
    echo '<tr><td><b>' . h($r['code']) . '</b></td><td>' . money($r['bonus_coins']) . '</td><td>' . h(ist_fmt($r['expires_at'])) . '</td><td>' . (int)$r['used_count'] . ' / ' . ($r['global_limit'] === null ? 'unlimited' : (int)$r['global_limit']) . '</td><td>' . (int)$r['per_user_limit'] .
         '</td><td>' . badge($r['is_active'] ? 'active' : 'draft') . '</td><td class="row"><a class="btn sm ghost" href="?edit=' . (int)$r['id'] . '">Edit</a>' .
         '<form method="post" class="inline">' . csrf_field() . '<input type="hidden" name="action" value="toggle"><input type="hidden" name="id" value="' . (int)$r['id'] . '"><button class="btn sm ghost">' . ($r['is_active'] ? 'Deactivate' : 'Activate') . '</button></form>' .
         '<form method="post" class="inline" data-confirm="Delete this promo code?">' . csrf_field() . '<input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="' . (int)$r['id'] . '"><button class="btn sm bad">Delete</button></form></td></tr>';
echo '</table></div>';
page_foot();
