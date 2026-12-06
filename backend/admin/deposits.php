<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['finance']);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    try {
        if ($act === 'approve') {
            $uid = deposit_approve(db(), $id, $adm['id']);
            admin_log('deposit.approve', 'deposit', $id); flash('Deposit approved and coins credited');
            try { push_to_users([$uid], 'Deposit approved', 'Coins have been added to your wallet.'); } catch (Throwable $e) {}
        } elseif ($act === 'reject') {
            $note = post_str('note');
            $uid = deposit_reject(db(), $id, $adm['id'], $note);
            admin_log('deposit.reject', 'deposit', $id, ['note' => $note]); flash('Deposit rejected');
            try { push_to_users([$uid], 'Deposit rejected', 'Your deposit request was rejected.'); } catch (Throwable $e) {}
        }
    } catch (RuntimeException $e) { flash($e->getMessage(), 'err'); }
    catch (WalletException $e) { flash('Wallet error: ' . $e->errCode, 'err'); }
    redirect('deposits.php?status=' . urlencode((string)($_GET['status'] ?? 'pending')));
}

$status = $_GET['status'] ?? 'pending';
if (!in_array($status, ['pending', 'approved', 'rejected', 'all'], true)) $status = 'pending';
$page = cur_page(); $per = 25;
$where = $status === 'all' ? '' : 'WHERE d.status = ?'; $args = $status === 'all' ? [] : [$status];
$total = (int)scalar("SELECT COUNT(*) FROM deposits d $where", $args);
$list = rows("SELECT d.*, u.username, u.mobile, pm.name AS pm_name FROM deposits d JOIN users u ON u.id = d.user_id LEFT JOIN payment_methods pm ON pm.id = d.payment_method_id
              $where ORDER BY d.id DESC LIMIT $per OFFSET " . (($page - 1) * $per), $args);
page_head('Deposits');
echo '<p class="muted">Check the money in your bank / UPI app against the UTR before approving. Coins are credited only when you press Approve.</p><div class="tabs">';
foreach (['pending', 'approved', 'rejected', 'all'] as $s) echo '<a class="' . ($status === $s ? 'on' : '') . '" href="?status=' . $s . '">' . ucfirst($s) . '</a>';
echo '</div><div class="card scroll"><table><tr><th>Ref</th><th>User</th><th>Amount</th><th>Coins</th><th>UTR</th><th>Method</th><th>Time (IST)</th><th>Status</th><th>Action</th></tr>';
foreach ($list as $d) {
    echo '<tr><td>' . h($d['deposit_ref']) . '</td><td><a href="user_view.php?id=' . (int)$d['user_id'] . '">' . h($d['username']) . '</a><br><span class="muted">' . h($d['mobile']) . '</span></td><td>' . money($d['amount']) . '</td><td>' . money($d['coins']) .
         '</td><td>' . h($d['utr_number']) . '</td><td>' . h($d['pm_name']) . '</td><td>' . h(ist_fmt($d['created_at'])) . '</td><td>' . badge($d['status']) . '<br><span class="muted">' . h($d['admin_note']) . '</span></td><td>';
    if ($d['status'] === 'pending')
        echo '<form method="post" class="inline" data-confirm="Payment verified? This credits ' . h(money($d['coins'])) . ' coins.">' . csrf_field() . '<input type="hidden" name="action" value="approve"><input type="hidden" name="id" value="' . (int)$d['id'] . '"><button class="btn sm ok">Approve</button></form> ' .
             '<form method="post" class="inline" data-confirm="Reject this deposit?">' . csrf_field() . '<input type="hidden" name="action" value="reject"><input type="hidden" name="id" value="' . (int)$d['id'] . '"><input name="note" placeholder="Reason" style="width:120px"><button class="btn sm bad">Reject</button></form>';
    echo '</td></tr>';
}
echo '</table></div>' . pager($total, $per, $page);
page_foot();
