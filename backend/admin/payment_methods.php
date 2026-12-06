<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['finance']);
$edit = (int)($_GET['edit'] ?? 0);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    if ($act === 'save') {
        $name = post_str('name', 80); $type = post_str('type', 10); $upi = post_str('upi_id', 100); $ins = mb_substr(trim((string)($_POST['instructions'] ?? '')), 0, 2000);
        $order = post_int('sort_order'); $active = isset($_POST['is_active']) ? 1 : 0; $err = null; $qr = admin_upload('qr', 'payments', $err);
        if ($name === '' || !in_array($type, ['upi', 'gateway', 'manual'], true)) flash('Enter a name and choose a type', 'err');
        elseif ($upi !== '' && !preg_match('/^[A-Za-z0-9.\-_]{2,60}@[A-Za-z]{2,30}$/', $upi)) flash('Enter a valid UPI ID', 'err');
        elseif ($err) flash($err, 'err');
        else {
            if ($id) { $old = scalar('SELECT qr_image_path FROM payment_methods WHERE id = ?', [$id]);
                db()->prepare('UPDATE payment_methods SET name=?, type=?, upi_id=?, instructions=?, sort_order=?, is_active=?, qr_image_path=COALESCE(?, qr_image_path) WHERE id=?')->execute([$name, $type, $upi ?: null, $ins ?: null, $order, $active, $qr, $id]);
                if ($qr) delete_upload($old);
            } else db()->prepare('INSERT INTO payment_methods (name, type, upi_id, instructions, sort_order, is_active, qr_image_path) VALUES (?,?,?,?,?,?,?)')->execute([$name, $type, $upi ?: null, $ins ?: null, $order, $active, $qr]);
            admin_log('payment_method.save', 'payment_method', $id); flash('Saved');
        }
    } elseif ($act === 'delete') {
        delete_upload(scalar('SELECT qr_image_path FROM payment_methods WHERE id = ?', [$id]));
        db()->prepare('DELETE FROM payment_methods WHERE id = ?')->execute([$id]); flash('Deleted');
    }
    redirect('payment_methods.php');
}
$p = $edit ? row('SELECT * FROM payment_methods WHERE id = ?', [$edit]) : null;
page_head('Payment Methods (Deposit)');
echo '<div class="card"><h3>' . ($p ? 'Edit' : 'Add') . ' method</h3><form method="post" enctype="multipart/form-data">' . csrf_field() . '<input type="hidden" name="action" value="save"><input type="hidden" name="id" value="' . (int)($p['id'] ?? 0) . '"><div class="cols">' .
     f_input('Name (e.g. PhonePe / Google Pay)', 'name', $p['name'] ?? '', 'text', 'required') . f_select('Type', 'type', ['upi' => 'UPI', 'gateway' => 'Payment gateway', 'manual' => 'Manual / bank'], $p['type'] ?? 'upi') .
     f_input('UPI ID', 'upi_id', $p['upi_id'] ?? '') . f_input('QR code image', 'qr', '', 'file', 'accept="image/*"') . f_input('Order', 'sort_order', $p['sort_order'] ?? 0, 'number') . '</div>' .
     f_text('Payment instructions shown to users', 'instructions', $p['instructions'] ?? '', 3) . '<label><input type="checkbox" name="is_active" value="1" ' . (!$p || $p['is_active'] ? 'checked' : '') . '> Active</label><button class="btn">Save</button> ' . ($p ? '<a class="btn ghost" href="payment_methods.php">Cancel</a>' : '') . '</form></div>';
echo '<div class="card scroll"><table><tr><th>QR</th><th>Name</th><th>Type</th><th>UPI ID</th><th>Status</th><th></th></tr>';
foreach (rows('SELECT * FROM payment_methods ORDER BY sort_order, id') as $r)
    echo '<tr><td>' . ($r['qr_image_path'] ? '<img class="thumb" src="' . h(file_url($r['qr_image_path'])) . '" alt="">' : '') . '</td><td>' . h($r['name']) . '</td><td>' . h($r['type']) . '</td><td>' . h($r['upi_id']) . '</td><td>' . badge($r['is_active'] ? 'active' : 'draft') .
         '</td><td class="row"><a class="btn sm ghost" href="?edit=' . (int)$r['id'] . '">Edit</a><form method="post" class="inline" data-confirm="Delete?">' . csrf_field() . '<input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="' . (int)$r['id'] . '"><button class="btn sm bad">Delete</button></form></td></tr>';
echo '</table></div>';
page_foot();
