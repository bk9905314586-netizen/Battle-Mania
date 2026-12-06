<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['manager']);
$edit = (int)($_GET['edit'] ?? 0);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    if ($act === 'save') {
        $name = post_str('name', 100); $desc = post_str('description'); $order = post_int('sort_order'); $active = isset($_POST['is_active']) ? 1 : 0; $err = null;
        $img = admin_upload('image', 'categories', $err);
        if ($name === '') flash('Name is required', 'err');
        elseif ($err) flash($err, 'err');
        elseif (!$id && !$img) flash('Choose a category image', 'err');
        else {
            if ($id) {
                $old = scalar('SELECT image_path FROM categories WHERE id = ?', [$id]);
                db()->prepare('UPDATE categories SET name=?, description=?, sort_order=?, is_active=?, image_path=COALESCE(?, image_path) WHERE id=?')->execute([$name, $desc ?: null, $order, $active, $img, $id]);
                if ($img) delete_upload($old);
            } else {
                db()->prepare('INSERT INTO categories (name, description, sort_order, is_active, image_path) VALUES (?,?,?,?,?)')->execute([$name, $desc ?: null, $order, $active, $img]);
                $id = (int)db()->lastInsertId();
            }
            admin_log('category.save', 'category', $id); flash('Category saved');
        }
    } elseif ($act === 'delete') {
        if ((int)scalar('SELECT COUNT(*) FROM tournaments WHERE category_id = ?', [$id]) > 0) flash('This category has tournaments. Move or delete them first, or just disable the category.', 'err');
        else {
            delete_upload(scalar('SELECT image_path FROM categories WHERE id = ?', [$id]));
            db()->prepare('DELETE FROM categories WHERE id = ?')->execute([$id]); admin_log('category.delete', 'category', $id); flash('Category deleted');
        }
    }
    redirect('categories.php');
}

$c = $edit ? row('SELECT * FROM categories WHERE id = ?', [$edit]) : null;
page_head('Categories');
echo '<div class="card"><h3>' . ($c ? 'Edit category' : 'Add category') . '</h3><form method="post" enctype="multipart/form-data">' . csrf_field() . '<input type="hidden" name="action" value="save"><input type="hidden" name="id" value="' . (int)($c['id'] ?? 0) . '"><div class="cols">' .
     f_input('Name', 'name', $c['name'] ?? '', 'text', 'required') . f_input('Display position (small first)', 'sort_order', $c['sort_order'] ?? 0, 'number') .
     f_input('Image (JPG/PNG/WEBP, max 5 MB)', 'image', '', 'file', 'accept="image/*"') . '</div>' . f_text('Description', 'description', $c['description'] ?? '', 2) .
     '<label><input type="checkbox" name="is_active" value="1" ' . (!$c || $c['is_active'] ? 'checked' : '') . '> Active</label><button class="btn">Save</button> ' . ($c ? '<a class="btn ghost" href="categories.php">Cancel</a>' : '') . '</form></div>';
echo '<div class="card scroll"><table><tr><th>Image</th><th>Name</th><th>Position</th><th>Status</th><th>Tournaments</th><th></th></tr>';
foreach (rows('SELECT c.*, (SELECT COUNT(*) FROM tournaments t WHERE t.category_id = c.id) AS n FROM categories c ORDER BY sort_order, id') as $r)
    echo '<tr><td><img class="thumb" src="' . h(file_url($r['image_path'])) . '" alt=""></td><td>' . h($r['name']) . '</td><td>' . (int)$r['sort_order'] . '</td><td>' . badge($r['is_active'] ? 'active' : 'draft') . '</td><td>' . (int)$r['n'] . '</td><td class="row"><a class="btn sm ghost" href="?edit=' . (int)$r['id'] . '">Edit</a>' .
         '<form method="post" class="inline" data-confirm="Delete this category?">' . csrf_field() . '<input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="' . (int)$r['id'] . '"><button class="btn sm bad">Delete</button></form></td></tr>';
echo '</table></div>';
page_foot();
