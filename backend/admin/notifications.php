<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['manager']);
$types = ['general' => 'General announcement', 'tournament' => 'Tournament announcement', 'match_reminder' => 'Match reminder', 'match_result' => 'Match result', 'winning' => 'Winning reward', 'deposit' => 'Deposit update', 'withdrawal' => 'Withdrawal update'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    @set_time_limit(180);
    $title = post_str('title', 150); $msg = mb_substr(trim((string)($_POST['message'] ?? '')), 0, 1000);
    $type = post_str('type', 20); $target = post_str('target', 20); $tid = post_int('tournament_id');
    $pdo = db();
    if ($title === '' || $msg === '' || !isset($types[$type]) || !in_array($target, ['all', 'selected', 'tournament'], true)) { flash('Enter a title, a message and choose who to send to', 'err'); redirect('notifications.php'); }
    $ids = []; $missing = [];
    if ($target === 'selected') {
        foreach (preg_split('/[\s,;]+/', (string)($_POST['recipients'] ?? ''), -1, PREG_SPLIT_NO_EMPTY) as $r) {
            $uid = scalar('SELECT id FROM users WHERE username = ? OR mobile = ? OR email = ? OR player_id = ? LIMIT 1', [$r, norm_mobile($r), strtolower($r), strtoupper($r)]);
            if ($uid) $ids[(int)$uid] = true; else $missing[] = $r;
        }
        $ids = array_keys($ids);
        if (!$ids) { flash('No matching users found', 'err'); redirect('notifications.php'); }
    }
    if ($target === 'tournament' && !scalar('SELECT 1 FROM tournaments WHERE id = ?', [$tid])) { flash('Choose a tournament', 'err'); redirect('notifications.php'); }

    $pdo->beginTransaction();
    $pdo->prepare('INSERT INTO notifications (title, message, type, target, tournament_id, created_by) VALUES (?,?,?,?,?,?)')->execute([$title, $msg, $type, $target, $target === 'tournament' ? $tid : null, $adm['id']]);
    $nid = (int)$pdo->lastInsertId();
    if ($target === 'all') $pdo->prepare("INSERT INTO user_notifications (notification_id, user_id) SELECT ?, id FROM users WHERE status = 'active'")->execute([$nid]);
    elseif ($target === 'tournament') $pdo->prepare("INSERT IGNORE INTO user_notifications (notification_id, user_id) SELECT DISTINCT ?, p.user_id FROM tournament_participants p JOIN matches m ON m.id = p.match_id WHERE m.tournament_id = ? AND p.status = 'joined'")->execute([$nid, $tid]);
    else { $in = $pdo->prepare('INSERT IGNORE INTO user_notifications (notification_id, user_id) VALUES (?,?)'); foreach ($ids as $u) $in->execute([$nid, $u]); }
    $count = (int)scalar('SELECT COUNT(*) FROM user_notifications WHERE notification_id = ?', [$nid]);
    $pdo->commit();

    // push (optional; the in-app inbox already has the message)
    $pushed = 0;
    try {
        $tokens = $pdo->prepare('SELECT d.fcm_token FROM user_devices d JOIN user_notifications un ON un.user_id = d.user_id WHERE un.notification_id = ?');
        $tokens->execute([$nid]);
        $pushed = fcm_send($tokens->fetchAll(PDO::FETCH_COLUMN), $title, $msg, ['type' => $type]);
        if ($pushed) $pdo->prepare('UPDATE notifications SET push_sent = 1 WHERE id = ?')->execute([$nid]);
    } catch (Throwable $e) { error_log('push: ' . $e->getMessage()); }
    admin_log('notification.send', 'notification', $nid, ['target' => $target, 'users' => $count]);
    flash("Sent to $count user(s) in the app inbox; push delivered to $pushed device(s)." . ($missing ? ' Not found: ' . implode(', ', array_slice($missing, 0, 10)) : ''));
    redirect('notifications.php');
}

$tour = [0 => '-- choose --'];
foreach (rows('SELECT id, name FROM tournaments ORDER BY id DESC LIMIT 200') as $t) $tour[$t['id']] = $t['name'];
page_head('Notifications');
echo '<div class="card"><h3>Send notification</h3><form method="post" data-confirm="Send this notification now?">' . csrf_field() . '<div class="cols">' . f_input('Title', 'title', '', 'text', 'required maxlength="150"') .
     f_select('Type', 'type', $types, 'general') . f_select('Send to', 'target', ['all' => 'All users', 'selected' => 'Selected users', 'tournament' => 'Players of a tournament'], 'all') . f_select('Tournament (if chosen above)', 'tournament_id', $tour, 0) . '</div>' .
     f_text('Selected users: usernames, mobile numbers, emails or player IDs, separated by comma or new line', 'recipients', '', 2) . f_text('Message', 'message', '', 4, 'required maxlength="1000"') . '<button class="btn">Send</button></form></div>';
echo '<div class="card scroll"><table><tr><th>Time (IST)</th><th>Title</th><th>Type</th><th>Target</th><th>Users</th><th>Push</th></tr>';
foreach (rows('SELECT n.*, (SELECT COUNT(*) FROM user_notifications un WHERE un.notification_id = n.id) AS cnt FROM notifications n WHERE n.target <> \'selected\' OR n.created_by IS NOT NULL ORDER BY n.id DESC LIMIT 40') as $n)
    echo '<tr><td>' . h(ist_fmt($n['created_at'])) . '</td><td class="wrapc"><b>' . h($n['title']) . '</b><br><span class="muted">' . h(mb_substr($n['message'], 0, 120)) . '</span></td><td>' . h($n['type']) . '</td><td>' . h($n['target']) . '</td><td>' . (int)$n['cnt'] . '</td><td>' . ($n['push_sent'] ? 'yes' : 'no') . '</td></tr>';
echo '</table></div>';
page_foot();
