<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['finance']);
$flow = ['pending' => ['processing', 'approved', 'rejected'], 'processing' => ['approved', 'rejected'], 'approved' => ['completed', 'rejected'], 'completed' => [], 'rejected' => []];
$status = $_GET['status'] ?? 'pending';
if (!in_array($status, ['pending', 'processing', 'approved', 'completed', 'rejected', 'all'], true)) $status = 'pending';
$method = $_GET['method'] ?? 'all';
if (!in_array($method, ['bank', 'upi', 'google_play', 'all'], true)) $method = 'all';
$back = 'withdrawals.php?status=' . urlencode($status) . '&method=' . urlencode($method);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 20); $id = post_int('id');
    try {
        if ($act === 'status') {
            $new = post_str('new_status', 20);
            $uid = withdrawal_transition(db(), $id, $new, post_str('note'), post_str('payout_ref', 80), $adm['id']);
            admin_log('withdrawal.' . $new, 'withdrawal', $id); flash('Withdrawal marked ' . $new . ($new === 'rejected' ? ' and coins refunded' : ''));
            try { push_to_users([$uid], 'Withdrawal update', 'Your withdrawal is now ' . $new . '.'); } catch (Throwable $e) {}
        } elseif ($act === 'send_code') {
            // one step for Google Play: take the request, give the redeem code, approve
            $w = row('SELECT status, method FROM withdrawals WHERE id = ?', [$id]);
            if (!$w || $w['method'] !== 'google_play') throw new RuntimeException('Not a Google Play withdrawal');
            if ($w['status'] === 'pending') withdrawal_transition(db(), $id, 'processing', '', '', $adm['id']);
            $uid = redeem_assign(db(), $id, post_int('code_id'), strtoupper(preg_replace('/\s+/', '', post_str('new_code', 100))), $adm['id']);
            if (scalar('SELECT status FROM withdrawals WHERE id = ?', [$id]) === 'processing') withdrawal_transition(db(), $id, 'approved', '', '', $adm['id']);
            admin_log('withdrawal.code_sent', 'withdrawal', $id);
            flash('Redeem code given to the user and the withdrawal approved');
            try { push_to_users([$uid], 'Redeem code ready', 'Your Google Play redeem code is ready in Withdrawal History.'); } catch (Throwable $e) {}
        }
    } catch (RuntimeException $e) { flash($e->getMessage(), 'err'); }
    catch (WalletException $e) { flash('Wallet error: ' . $e->errCode, 'err'); }
    redirect($back);
}

$page = cur_page(); $per = 15;
$conds = []; $args = [];
if ($status !== 'all') { $conds[] = 'w.status = ?'; $args[] = $status; }
if ($method !== 'all') { $conds[] = 'w.method = ?'; $args[] = $method; }
$where = $conds ? 'WHERE ' . implode(' AND ', $conds) : '';
$total = (int)scalar("SELECT COUNT(*) FROM withdrawals w $where", $args);
$list = rows("SELECT w.*, u.username, u.mobile, u.player_id, rc.code AS rcode FROM withdrawals w JOIN users u ON u.id = w.user_id
              LEFT JOIN redeem_codes rc ON rc.assigned_withdrawal_id = w.id $where ORDER BY w.id DESC LIMIT $per OFFSET " . (($page - 1) * $per), $args);
$avail = rows("SELECT id, code, face_value FROM redeem_codes WHERE status = 'available' ORDER BY id LIMIT 300");
$availOpts = ['0' => '-- pick from stock (or type below) --'];
foreach ($avail as $c) $availOpts[$c['id']] = $c['code'] . ($c['face_value'] ? ' (' . money($c['face_value']) . ')' : '');

page_head('Withdrawals');
$mLabels = ['all' => 'All methods', 'bank' => 'Bank', 'upi' => 'UPI', 'google_play' => 'Google Play code'];
echo '<div class="tabs">';
foreach ($mLabels as $k => $l) echo '<a class="' . ($method === $k ? 'on' : '') . '" href="?method=' . $k . '&status=' . urlencode($status) . '">' . h($l) . '</a>';
echo '</div><div class="tabs">';
foreach (['pending', 'processing', 'approved', 'completed', 'rejected', 'all'] as $s) echo '<a class="' . ($status === $s ? 'on' : '') . '" href="?status=' . $s . '&method=' . urlencode($method) . '">' . ucfirst($s) . '</a>';
echo '</div>';
foreach ($list as $w) {
    $gp = $w['method'] === 'google_play';
    echo '<div class="card"><div class="row"><b>' . h($w['request_id']) . '</b>' . badge($w['status']) . '<span class="muted">' . h(ist_fmt($w['created_at'])) . '</span></div>';
    echo '<p><a href="user_view.php?id=' . (int)$w['user_id'] . '">' . h($w['username']) . '</a> (' . h($w['player_id']) . ', ' . h($w['mobile']) . ') &middot; <b>' . strtoupper(h(str_replace('_', ' ', $w['method']))) . '</b> &middot; Amount ' . money($w['amount']) . ', charge ' . money($w['charge']) . ', <b>pay ' . money($w['net_amount']) . '</b></p>';
    if ($w['method'] === 'bank') echo '<p>Holder: <b>' . h($w['account_holder']) . '</b><br>A/C: <b>' . h($w['account_number']) . '</b><br>IFSC: <b>' . h($w['ifsc_code']) . '</b> &middot; ' . h($w['bank_name']) . '</p>';
    if ($w['method'] === 'upi') echo '<p>UPI ID: <b>' . h($w['upi_id']) . '</b></p>';
    if ($gp) echo '<p>Redeem code: ' . ($w['rcode'] ? '<b>' . h($w['rcode']) . '</b> <span class="muted">(shown to the user in a box with a copy button)</span>' : '<span class="muted">not given yet</span>') . '</p>';
    if ($w['admin_note'] || (!$gp && $w['payout_reference'])) echo '<p class="muted">Note: ' . h($w['admin_note']) . ($gp ? '' : ' &middot; Ref: ' . h($w['payout_reference'])) . '</p>';

    if ($gp && !$w['rcode'] && in_array($w['status'], ['pending', 'processing', 'approved'], true)) {
        echo '<form method="post" class="cols" data-confirm="Give this code to this user and approve?">' . csrf_field() . '<input type="hidden" name="action" value="send_code"><input type="hidden" name="id" value="' . (int)$w['id'] . '">' .
             f_select('Pick a code from stock', 'code_id', $availOpts, '0') . f_input('...or type the redeem code here', 'new_code') . '<label>&nbsp;<button class="btn ok">Approve & send code</button></label></form>';
    }
    $next = $flow[$w['status']] ?? [];
    if ($next) {
        $opts = []; foreach ($next as $n) $opts[$n] = ucfirst($n);
        echo '<form method="post" class="cols" data-confirm="Update this withdrawal? Rejecting refunds the coins.">' . csrf_field() . '<input type="hidden" name="action" value="status"><input type="hidden" name="id" value="' . (int)$w['id'] . '">' .
             f_select('Change status to', 'new_status', $opts, $gp && !$w['rcode'] ? 'rejected' : $next[0]) . f_input('Note to user (shown on rejection)', 'note') . ($gp ? '' : f_input('Payment reference / UTR (optional)', 'payout_ref')) . '<label>&nbsp;<button class="btn">Update</button></label></form>';
    }
    echo '</div>';
}
if (!$list) echo '<p class="muted">No withdrawals here.</p>';
echo pager($total, $per, $page);
page_foot();
