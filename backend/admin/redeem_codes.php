<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['finance']);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20);
    if ($act === 'add') {
        $added = 0; $skipped = 0;
        $ins = db()->prepare("INSERT IGNORE INTO redeem_codes (code, face_value, status) VALUES (?,?,'available')");
        foreach (preg_split('/\R/', (string)($_POST['codes'] ?? '')) as $line) {
            $line = trim($line); if ($line === '') continue;
            $parts = array_map('trim', explode(',', $line, 2));
            $code = strtoupper(preg_replace('/\s+/', '', $parts[0]));
            if (strlen($code) < 6 || strlen($code) > 100) { $skipped++; continue; }
            $val = isset($parts[1]) && is_numeric($parts[1]) ? (float)$parts[1] : null;
            $ins->execute([$code, $val]);
            if ($ins->rowCount() === 1) $added++; else $skipped++;
        }
        admin_log('redeem.add', null, null, ['added' => $added, 'skipped' => $skipped]);
        flash("$added code(s) added" . ($skipped ? ", $skipped skipped (duplicate or invalid)" : ''));
    } elseif ($act === 'void') {
        db()->prepare("UPDATE redeem_codes SET status = 'void' WHERE id = ? AND status = 'available'")->execute([post_int('id')]);
        admin_log('redeem.void', 'redeem_code', post_int('id')); flash('Code voided');
    }
    redirect('redeem_codes.php');
}

$status = $_GET['status'] ?? 'available';
if (!in_array($status, ['available', 'assigned', 'redeemed', 'void', 'all'], true)) $status = 'available';
$page = cur_page(); $per = 30;
$where = $status === 'all' ? '' : 'WHERE rc.status = ?'; $args = $status === 'all' ? [] : [$status];
$total = (int)scalar("SELECT COUNT(*) FROM redeem_codes rc $where", $args);
page_head('Google Play Redeem Codes');
echo '<div class="card"><h3>Add codes</h3><form method="post">' . csrf_field() . '<input type="hidden" name="action" value="add">' .
     f_text('One code per line. Optional value after a comma, e.g. ABCD-EFGH-IJKL,100', 'codes', '', 5, 'required') . '<button class="btn">Add to stock</button></form></div><div class="tabs">';
foreach (['available', 'assigned', 'redeemed', 'void', 'all'] as $s) echo '<a class="' . ($status === $s ? 'on' : '') . '" href="?status=' . $s . '">' . ucfirst($s) . '</a>';
echo '</div><div class="card scroll"><table><tr><th>Code</th><th>Value</th><th>Status</th><th>Assigned to</th><th>Withdrawal</th><th>Assigned (IST)</th><th></th></tr>';
foreach (rows("SELECT rc.*, u.username, w.request_id FROM redeem_codes rc LEFT JOIN users u ON u.id = rc.assigned_user_id LEFT JOIN withdrawals w ON w.id = rc.assigned_withdrawal_id
               $where ORDER BY rc.id DESC LIMIT $per OFFSET " . (($page - 1) * $per), $args) as $c) {
    echo '<tr><td>' . h($c['code']) . '</td><td>' . ($c['face_value'] !== null ? money($c['face_value']) : '') . '</td><td>' . badge($c['status']) . '</td><td>' . h($c['username']) . '</td><td>' . h($c['request_id']) . '</td><td>' . h(ist_fmt($c['assigned_at'])) . '</td><td>';
    if ($c['status'] === 'available') echo '<form method="post" class="inline" data-confirm="Void this code?">' . csrf_field() . '<input type="hidden" name="action" value="void"><input type="hidden" name="id" value="' . (int)$c['id'] . '"><button class="btn sm bad">Void</button></form>';
    echo '</td></tr>';
}
echo '</table></div>' . pager($total, $per, $page);
page_foot();
