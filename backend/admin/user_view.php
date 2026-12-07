<?php
require_once __DIR__ . '/inc/init.php';
$adm = require_admin(['manager', 'finance', 'support']);
$id = (int)($_GET['id'] ?? 0);
$u = row('SELECT u.*, p.free_fire_uid, p.free_fire_name, p.total_matches, p.total_wins, p.total_kills, p.total_winning_coins,
                 w.balance, w.winning_balance, w.total_deposited, w.total_withdrawn, w.total_winnings
          FROM users u LEFT JOIN user_profiles p ON p.user_id = u.id LEFT JOIN wallets w ON w.user_id = u.id WHERE u.id = ?', [$id]);
if (!$u) { http_response_code(404); exit('User not found'); }

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $act = post_str('action', 30);
    try {
        if ($act === 'block' || $act === 'unblock') {
            if (!has_role(['manager'])) throw new RuntimeException('No permission');
            $reason = post_str('reason');
            if ($act === 'block' && $reason === '') throw new RuntimeException('Enter a reason to block');
            db()->prepare('UPDATE users SET status = ?, block_reason = ? WHERE id = ?')->execute([$act === 'block' ? 'blocked' : 'active', $act === 'block' ? $reason : null, $id]);
            if ($act === 'block') db()->prepare('UPDATE auth_tokens SET revoked = 1 WHERE user_id = ?')->execute([$id]);
            admin_log('user.' . $act, 'user', $id, ['reason' => $reason]);
            flash('User ' . $act . 'ed');
        } elseif ($act === 'adjust') {
            if (!has_role(['finance'])) throw new RuntimeException('No permission');
            $amount = post_num('amount'); $dir = post_str('direction', 10); $reason = post_str('reason'); $bucket = post_str('bucket', 10) === 'winning' ? 'winning' : 'deposit';
            if ($amount <= 0) throw new RuntimeException('Enter a valid amount');
            if (!in_array($dir, ['credit', 'debit'], true)) throw new RuntimeException('Choose credit or deduction');
            if (mb_strlen($reason) < 5) throw new RuntimeException('A reason (at least 5 characters) is required');
            $r = wallet_apply(db(), $id, $dir === 'credit' ? 'admin_credit' : 'admin_deduction', $dir, $amount,
                ['description' => 'Admin ' . ($dir === 'credit' ? 'credit' : 'deduction') . ': ' . $reason, 'reference_type' => 'admin', 'bucket' => $bucket, 'reason' => $reason, 'admin_id' => $adm['id']]);
            admin_log('wallet.adjust', 'user', $id, ['direction' => $dir, 'amount' => $amount, 'reason' => $reason, 'txn' => $r['txn_id']]);
            flash(money($amount) . ' coins ' . ($dir === 'credit' ? 'added' : 'deducted') . '. New balance ' . $r['balance_after']);
        }
    } catch (WalletException $e) { flash($e->errCode === 'insufficient_balance' ? 'User does not have enough coins' : 'Wallet error: ' . $e->errCode, 'err'); }
    catch (RuntimeException $e) { flash($e->getMessage(), 'err'); }
    redirect('user_view.php?id=' . $id);
}

$refCnt = scalar('SELECT COUNT(*) FROM referrals WHERE referrer_id = ?', [$id]);
$refCoins = scalar('SELECT COALESCE(SUM(reward_referrer),0) FROM referrals WHERE referrer_id = ?', [$id]);
page_head('User: ' . $u['username']);
echo '<div class="grid"><div class="stat"><b>' . money($u['balance'] - $u['winning_balance']) . '</b><span>Deposit coins (play only)</span></div><div class="stat"><b>' . money($u['winning_balance']) . '</b><span>Winning coins (withdrawable)</span></div><div class="stat"><b>' . money($u['total_deposited']) . '</b><span>Deposited</span></div>' .
     '<div class="stat"><b>' . money($u['total_withdrawn']) . '</b><span>Withdrawn</span></div><div class="stat"><b>' . money($u['total_winnings']) . '</b><span>Winnings</span></div>' .
     '<div class="stat"><b>' . (int)$u['total_matches'] . ' / ' . (int)$u['total_wins'] . '</b><span>Matches / Wins</span></div><div class="stat"><b>' . (int)$u['total_kills'] . '</b><span>Kills</span></div></div>';
echo '<div class="card" style="margin-top:16px"><h3>Profile</h3><table>';
foreach (['Player ID' => $u['player_id'], 'Name' => $u['first_name'] . ' ' . $u['last_name'], 'Username' => $u['username'], 'Mobile' => $u['mobile'], 'Email' => $u['email'],
          'Free Fire UID / name' => $u['free_fire_uid'] . ' / ' . $u['free_fire_name'], 'Promo / referral code used' => $u['promo_code_used'], 'Own referral code' => $u['referral_code'], 'Total referrals' => $refCnt, 'Referral coins earned' => money($refCoins), 'Referred by (user id)' => $u['referred_by'], 'Registered' => ist_fmt($u['created_at']), 'Last login' => ist_fmt($u['last_login_at'])] as $k => $v)
    echo '<tr><td class="muted">' . h($k) . '</td><td>' . h($v) . '</td></tr>';
echo '<tr><td class="muted">Status</td><td>' . badge($u['status']) . ' ' . h($u['block_reason']) . '</td></tr></table></div>';

if (has_role(['manager'])) {
    echo '<div class="card"><h3>' . ($u['status'] === 'active' ? 'Block account' : 'Unblock account') . '</h3><form method="post" class="row" data-confirm="Are you sure?">' . csrf_field();
    if ($u['status'] === 'active') echo '<input type="hidden" name="action" value="block"><input style="max-width:320px" name="reason" placeholder="Reason (required)" required><button class="btn bad">Block</button>';
    else echo '<input type="hidden" name="action" value="unblock"><button class="btn ok">Unblock</button>';
    echo '</form></div>';
}
if (has_role(['finance'])) {
    echo '<div class="card"><h3>Adjust coins</h3><form method="post" data-confirm="Apply this wallet adjustment?">' . csrf_field() . '<input type="hidden" name="action" value="adjust"><div class="cols">' .
         f_input('Amount', 'amount', '', 'number', 'step="0.01" min="0.01" required') . f_select('Type', 'direction', ['credit' => 'Add coins', 'debit' => 'Deduct coins'], 'credit') . f_select('Coins kind', 'bucket', ['deposit' => 'Deposit coins (play only)', 'winning' => 'Winning coins (withdrawable)'], 'deposit') .
         f_input('Reason (required, saved in audit log)', 'reason', '', 'text', 'required minlength="5"') . '</div><button class="btn">Apply</button></form></div>';
}

echo '<h2>Tournament history</h2><div class="card scroll"><table><tr><th>Match</th><th>Date (IST)</th><th>Fee</th><th>Entry</th><th>Match status</th><th>Pos</th><th>Kills</th><th>Reward</th></tr>';
foreach (rows('SELECT m.name, m.match_code, m.start_at, m.status AS mstatus, p.entry_fee_paid, p.status AS pstatus, r.position, r.kills, r.total_reward
                FROM tournament_participants p JOIN matches m ON m.id = p.match_id LEFT JOIN match_results r ON r.match_id = m.id AND r.user_id = p.user_id
                WHERE p.user_id = ? ORDER BY p.id DESC LIMIT 50', [$id]) as $r)
    echo '<tr><td>' . h($r['name'] . ' (' . $r['match_code'] . ')') . '</td><td>' . h(ist_fmt($r['start_at'])) . '</td><td>' . money($r['entry_fee_paid']) . '</td><td>' . badge($r['pstatus']) . '</td><td>' . badge($r['mstatus']) .
         '</td><td>' . h($r['position']) . '</td><td>' . h($r['kills']) . '</td><td>' . money($r['total_reward']) . '</td></tr>';
echo '</table></div><h2>Wallet transactions (latest 40)</h2><div class="card scroll"><table><tr><th>Txn ID</th><th>Type</th><th>Amount</th><th>Before</th><th>After</th><th>Time (IST)</th><th>Description</th></tr>';
foreach (rows('SELECT * FROM wallet_transactions WHERE user_id = ? ORDER BY id DESC LIMIT 40', [$id]) as $t)
    echo '<tr><td>' . h($t['txn_id']) . '</td><td>' . h($t['type']) . '</td><td>' . ($t['direction'] === 'credit' ? '+' : '-') . money($t['amount']) . '</td><td>' . money($t['balance_before']) . '</td><td>' . money($t['balance_after']) .
         '</td><td>' . h(ist_fmt($t['created_at'])) . '</td><td class="wrapc">' . h($t['description']) . '</td></tr>';
echo '</table></div>';
page_foot();
