<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['manager']);
$edit = (int)($_GET['edit'] ?? 0);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    if ($act === 'save') {
        $title = post_str('title', 120); $desc = post_str('description'); $link = post_str('link_url', 500);
        $order = post_int('sort_order'); $active = isset($_POST['is_active']) ? 1 : 0; $err = null;
        $img = admin_upload('image', 'banners', $err);
        if ($title === '') flash('Title is required', 'err');
        elseif ($link !== '' && !preg_match('#^https?://#i', $link)) flash('Link must start with http:// or https://', 'err');
        elseif ($err) flash($err, 'err');
        elseif (!$id && !$img) flash('Choose a banner image', 'err');
        else {
            if ($id) {
                $old = scalar('SELECT image_path FROM banners WHERE id = ?', [$id]);
                db()->prepare('UPDATE banners SET title=?, description=?, link_url=?, sort_order=?, is_active=?, image_path=COALESCE(?, image_path) WHERE id=?')
                    ->execute([$title, $desc ?: null, $link ?: null, $order, $active, $img, $id]);
                if ($img) delete_upload($old);
            } else {
                db()->prepare('INSERT INTO banners (title, description, link_url, sort_order, is_active, image_path) VALUES (?,?,?,?,?,?)')->execute([$title, $desc ?: null, $link ?: null, $order, $active, $img]);
                $id = (int)db()->lastInsertId();
            }
            admin_log('banner.save', 'banner', $id); flash('Banner saved');
        }
    } elseif ($act === 'toggle') {
        db()->prepare('UPDATE banners SET is_active = 1 - is_active WHERE id = ?')->execute([$id]); flash('Updated');
    } elseif ($act === 'delete') {
        delete_upload(scalar('SELECT image_path FROM banners WHERE id = ?', [$id]));
        db()->prepare('DELETE FROM banners WHERE id = ?')->execute([$id]); admin_log('banner.delete', 'banner', $id); flash('Banner deleted');
    }
    redirect('banners.php');
}

$b = $edit ? row('SELECT * FROM banners WHERE id = ?', [$edit]) : null;
page_head('Banners');
echo '<div class="card"><h3>' . ($b ? 'Edit banner' : 'Add banner') . '</h3><form method="post" enctype="multipart/form-data">' . csrf_field() . '<input type="hidden" name="action" value="save"><input type="hidden" name="id" value="' . (int)($b['id'] ?? 0) . '"><div class="cols">' .
     f_input('Title', 'title', $b['title'] ?? '', 'text', 'required') . f_input('Click link (https://...)', 'link_url', $b['link_url'] ?? '', 'url') .
     f_input('Order (small number first)', 'sort_order', $b['sort_order'] ?? 0, 'number') . f_input('Image (JPG/PNG/WEBP, max 5 MB)', 'image', '', 'file', 'accept="image/*"') . '</div>' .
     f_text('Description', 'description', $b['description'] ?? '', 2) . '<label><input type="checkbox" name="is_active" value="1" ' . (!$b || $b['is_active'] ? 'checked' : '') . '> Active (show in app)</label>' .
     '<button class="btn">Save</button> ' . ($b ? '<a class="btn ghost" href="banners.php">Cancel</a>' : '') . '</form></div>';
echo '<div class="card scroll"><table><tr><th>Image</th><th>Title</th><th>Link</th><th>Order</th><th>Status</th><th></th></tr>';
foreach (rows('SELECT * FROM banners ORDER BY sort_order, id') as $r) {
    echo '<tr><td><img class="thumb" src="' . h(file_url($r['image_path'])) . '" alt=""></td><td>' . h($r['title']) . '</td><td class="wrapc">' . h($r['link_url']) . '</td><td>' . (int)$r['sort_order'] . '</td><td>' . badge($r['is_active'] ? 'active' : 'draft') . '</td><td class="row">' .
         '<a class="btn sm ghost" href="?edit=' . (int)$r['id'] . '">Edit</a>' .
         '<form method="post" class="inline">' . csrf_field() . '<input type="hidden" name="action" value="toggle"><input type="hidden" name="id" value="' . (int)$r['id'] . '"><button class="btn sm ghost">' . ($r['is_active'] ? 'Disable' : 'Enable') . '</button></form>' .
         '<form method="post" class="inline" data-confirm="Delete this banner?">' . csrf_field() . '<input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="' . (int)$r['id'] . '"><button class="btn sm bad">Delete</button></form></td></tr>';
}
echo '</table></div>';
page_foot();
