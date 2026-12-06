<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
rate_limit('join', (string)$u['id'], 20, 60);

$matchId = (int)(input()['match_id'] ?? 0);
$ign = str_in('in_game_name', 50);
if ($matchId <= 0) json_error('Invalid match', 422, 'validation_error');

$pdo = db();
if ($ign === '') {
    $q = $pdo->prepare('SELECT free_fire_name FROM user_profiles WHERE user_id = ?');
    $q->execute([$u['id']]);
    $ign = (string)$q->fetchColumn();
}
if ($ign === '') json_error('Enter your Free Fire in-game name', 422, 'validation_error', ['in_game_name' => 'In-game name is required']);

try {
    $pdo->beginTransaction();

    // Lock the match row so two players can never take the same last slot
    $st = $pdo->prepare("SELECT m.*, t.status AS t_status FROM matches m JOIN tournaments t ON t.id = m.tournament_id WHERE m.id = ? FOR UPDATE");
    $st->execute([$matchId]);
    $m = $st->fetch();
    if (!$m || in_array($m['t_status'], ['draft', 'cancelled'], true)) { $pdo->rollBack(); json_error('Match not found', 404, 'not_found'); }
    if ($m['status'] !== 'upcoming' || strtotime($m['start_at'] . ' UTC') <= time()) { $pdo->rollBack(); json_error('Joining is closed for this match', 409, 'match_closed'); }

    $dup = $pdo->prepare('SELECT 1 FROM tournament_participants WHERE match_id = ? AND user_id = ?');
    $dup->execute([$matchId, $u['id']]);
    if ($dup->fetchColumn()) { $pdo->rollBack(); json_error('You have already joined this match', 409, 'already_joined'); }

    if ((int)$m['joined_count'] >= (int)$m['max_slots']) { $pdo->rollBack(); json_error('This match is full', 409, 'match_full'); }

    $fee = (float)$m['entry_fee'];
    $txnId = null; $balanceAfter = null;
    if ($fee > 0) {
        $w = wallet_apply($pdo, $u['id'], 'entry_fee', 'debit', $fee, [
            'description' => 'Entry fee - ' . $m['name'] . ' (' . $m['match_code'] . ')',
            'reference_type' => 'match', 'reference_id' => $matchId,
        ]);
        $txnId = $w['txn_id']; $balanceAfter = (float)$w['balance_after'];
    }

    $slotQ = $pdo->prepare('SELECT COALESCE(MAX(slot_number), 0) + 1 FROM tournament_participants WHERE match_id = ?');
    $slotQ->execute([$matchId]);
    $slot = (int)$slotQ->fetchColumn();

    $pdo->prepare('INSERT INTO tournament_participants (match_id, user_id, in_game_name, slot_number, entry_fee_paid, entry_txn_id) VALUES (?,?,?,?,?,?)')
        ->execute([$matchId, $u['id'], $ign, $slot, number_format($fee, 2, '.', ''), $txnId]);
    $pdo->prepare('UPDATE matches SET joined_count = joined_count + 1 WHERE id = ?')->execute([$matchId]);
    $pdo->commit();
} catch (WalletException $e) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    if ($e->errCode === 'insufficient_balance') json_error('Not enough coins. Please add coins to your wallet.', 402, 'insufficient_balance');
    if ($e->errCode === 'duplicate_transaction')  json_error('You have already joined this match', 409, 'already_joined');
    throw $e;
} catch (PDOException $e) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    if ((int)($e->errorInfo[1] ?? 0) === 1062) json_error('You have already joined this match', 409, 'already_joined');
    throw $e;
}

if ($balanceAfter === null) {
    $b = $pdo->prepare('SELECT balance FROM wallets WHERE user_id = ?'); $b->execute([$u['id']]); $balanceAfter = (float)$b->fetchColumn();
}
json_ok(['match_id' => $matchId, 'slot' => $slot, 'entry_fee' => $fee, 'wallet_balance' => $balanceAfter], 'Joined successfully');
