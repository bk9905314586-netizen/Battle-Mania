<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['manager', 'support']);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $id = post_int('id'); $reply = mb_substr(trim((string)($_POST['reply'] ?? '')), 0, 2000); $status = post_str('status', 20);
    $t = row('SELECT * FROM support_tickets WHERE id = ?', [$id]);
    if (!$t || !in_array($status, ['open', 'in_progress', 'resolved', 'closed'], true)) flash('Invalid request', 'err');
    else {
        db()->prepare('UPDATE support_tickets SET status = ?, admin_reply = COALESCE(NULLIF(?, \'\'), admin_reply), replied_by = ? WHERE id = ?')->execute([$status, $reply, $adm['id'], $id]);
        if ($reply !== '') { notify_user(db(), (int)$t['user_id'], 'Support reply', 'Your ticket ' . $t['ticket_ref'] . ' has a reply: ' . mb_substr($reply, 0, 200), 'general'); try { push_to_users([(int)$t['user_id']], 'Support reply', 'We replied to your ticket ' . $t['ticket_ref']); } catch (Throwable $e) {} }
        admin_log('support.reply', 'ticket', $id); flash('Ticket updated');
    }
    redirect('support.php?status=' . urlencode((string)($_GET['status'] ?? 'open')));
}
$status = $_GET['status'] ?? 'open';
if (!in_array($status, ['open', 'in_progress', 'resolved', 'closed', 'all'], true)) $status = 'open';
$where = $status === 'all' ? '' : 'WHERE t.status = ?'; $args = $status === 'all' ? [] : [$status];
page_head('Support tickets');
echo '<div class="tabs">';
foreach (['open', 'in_progress', 'resolved', 'closed', 'all'] as $s) echo '<a class="' . ($status === $s ? 'on' : '') . '" href="?status=' . $s . '">' . h(str_replace('_', ' ', ucfirst($s))) . '</a>';
echo '</div>';
foreach (rows("SELECT t.*, u.username, u.mobile FROM support_tickets t JOIN users u ON u.id = t.user_id $where ORDER BY t.id DESC LIMIT 50", $args) as $t) {
    echo '<div class="card"><div class="row"><b>' . h($t['ticket_ref']) . '</b>' . badge($t['status']) . '<span class="muted">' . h(ist_fmt($t['created_at'])) . ' &middot; <a href="user_view.php?id=' . (int)$t['user_id'] . '">' . h($t['username']) . '</a> ' . h($t['mobile']) . '</span></div>' .
         '<h3>' . h($t['subject']) . '</h3><p style="white-space:pre-wrap">' . h($t['message']) . '</p>' . ($t['admin_reply'] ? '<p class="muted" style="white-space:pre-wrap">Reply: ' . h($t['admin_reply']) . '</p>' : '') .
         '<form method="post">' . csrf_field() . '<input type="hidden" name="id" value="' . (int)$t['id'] . '">' . f_text('Reply to user', 'reply', '', 2) . '<div class="row">' . f_select('Status', 'status', ['open' => 'Open', 'in_progress' => 'In progress', 'resolved' => 'Resolved', 'closed' => 'Closed'], $t['status']) . '<button class="btn">Save</button></div></form></div>';
}
page_foot();
