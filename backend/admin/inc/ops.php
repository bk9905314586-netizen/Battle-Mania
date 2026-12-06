<?php
// Money-moving admin operations. Every one runs inside a DB transaction with row locks,
// so double clicks / two admins / refreshes can never pay or refund twice.

function deposit_approve(PDO $pdo, int $id, int $adminId): int {
    $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT * FROM deposits WHERE id = ? FOR UPDATE');
        $st->execute([$id]);
        $d = $st->fetch();
        if (!$d) throw new RuntimeException('Deposit not found');
        if ($d['status'] !== 'pending') throw new RuntimeException('This deposit is already ' . $d['status']);
        wallet_apply($pdo, (int)$d['user_id'], 'deposit', 'credit', $d['coins'], [
            'description' => 'Deposit ' . $d['deposit_ref'], 'reference_type' => 'deposit', 'reference_id' => $id, 'admin_id' => $adminId,
        ]);
        $pdo->prepare("UPDATE deposits SET status = 'approved', verified_by = ?, verified_at = UTC_TIMESTAMP() WHERE id = ?")->execute([$adminId, $id]);
        notify_user($pdo, (int)$d['user_id'], 'Deposit approved', $d['coins'] . ' coins have been added to your wallet.', 'deposit');
        $pdo->commit();
        return (int)$d['user_id'];
    } catch (Throwable $e) { if ($pdo->inTransaction()) $pdo->rollBack(); throw $e; }
}

function deposit_reject(PDO $pdo, int $id, int $adminId, string $note): int {
    $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT * FROM deposits WHERE id = ? FOR UPDATE');
        $st->execute([$id]);
        $d = $st->fetch();
        if (!$d) throw new RuntimeException('Deposit not found');
        if ($d['status'] !== 'pending') throw new RuntimeException('This deposit is already ' . $d['status']);
        $pdo->prepare("UPDATE deposits SET status = 'rejected', admin_note = ?, verified_by = ?, verified_at = UTC_TIMESTAMP() WHERE id = ?")->execute([$note ?: null, $adminId, $id]);
        notify_user($pdo, (int)$d['user_id'], 'Deposit rejected', 'Your deposit ' . $d['deposit_ref'] . ' was rejected.' . ($note ? ' Reason: ' . $note : ''), 'deposit');
        $pdo->commit();
        return (int)$d['user_id'];
    } catch (Throwable $e) { if ($pdo->inTransaction()) $pdo->rollBack(); throw $e; }
}

function withdrawal_transition(PDO $pdo, int $id, string $new, string $note, string $payoutRef, int $adminId): int {
    $allowed = ['pending' => ['processing', 'approved', 'rejected'], 'processing' => ['approved', 'rejected'],
                'approved' => ['completed', 'rejected'], 'completed' => [], 'rejected' => []];
    $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT * FROM withdrawals WHERE id = ? FOR UPDATE');
        $st->execute([$id]);
        $w = $st->fetch();
        if (!$w) throw new RuntimeException('Withdrawal not found');
        if (!in_array($new, $allowed[$w['status']] ?? [], true)) throw new RuntimeException('Cannot change status from ' . $w['status'] . ' to ' . $new);
        if ($new === 'completed' && $w['method'] === 'google_play') {
            $c = $pdo->prepare('SELECT COUNT(*) FROM redeem_codes WHERE assigned_withdrawal_id = ?');
            $c->execute([$id]);
            if (!(int)$c->fetchColumn()) throw new RuntimeException('Assign a redeem code before completing this withdrawal');
        }
        $pdo->prepare('UPDATE withdrawals SET status = ?, admin_note = ?, payout_reference = COALESCE(?, payout_reference), processed_by = ?, processed_at = UTC_TIMESTAMP() WHERE id = ?')
            ->execute([$new, $note ?: null, $payoutRef ?: null, $adminId, $id]);
        $msg = 'Your withdrawal ' . $w['request_id'] . ' is now ' . $new . '.';
        if ($new === 'rejected') {
            if (!(int)$w['refunded']) {
                wallet_apply($pdo, (int)$w['user_id'], 'refund', 'credit', $w['amount'], [
                    'description' => 'Refund - withdrawal ' . $w['request_id'] . ' rejected', 'reference_type' => 'withdrawal_refund', 'reference_id' => $id, 'admin_id' => $adminId,
                ]);
                $pdo->prepare('UPDATE withdrawals SET refunded = 1 WHERE id = ?')->execute([$id]);
            }
            // a code that may already have been shown to the user is voided, never re-issued
            $pdo->prepare("UPDATE redeem_codes SET status = 'void' WHERE assigned_withdrawal_id = ? AND status = 'assigned'")->execute([$id]);
            $msg .= ' Your coins have been refunded.' . ($note ? ' Reason: ' . $note : '');
        }
        if ($new === 'completed') {
            $pdo->prepare('UPDATE wallets SET total_withdrawn = total_withdrawn + ? WHERE user_id = ?')->execute([$w['amount'], $w['user_id']]);
        }
        notify_user($pdo, (int)$w['user_id'], 'Withdrawal update', $msg, 'withdrawal');
        $pdo->commit();
        return (int)$w['user_id'];
    } catch (Throwable $e) { if ($pdo->inTransaction()) $pdo->rollBack(); throw $e; }
}

// Give one redeem code to one google_play withdrawal. A code can only ever belong to one withdrawal.
function redeem_assign(PDO $pdo, int $wid, int $codeId, string $newCode, int $adminId): int {
    $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT * FROM withdrawals WHERE id = ? FOR UPDATE');
        $st->execute([$wid]);
        $w = $st->fetch();
        if (!$w) throw new RuntimeException('Withdrawal not found');
        if ($w['method'] !== 'google_play') throw new RuntimeException('Redeem codes are only for Google Play withdrawals');
        if (!in_array($w['status'], ['processing', 'approved'], true)) throw new RuntimeException('Set the withdrawal to Processing or Approved first');
        $ex = $pdo->prepare('SELECT COUNT(*) FROM redeem_codes WHERE assigned_withdrawal_id = ?');
        $ex->execute([$wid]);
        if ((int)$ex->fetchColumn()) throw new RuntimeException('A code is already assigned to this withdrawal');

        if ($newCode !== '') {
            try { $pdo->prepare("INSERT INTO redeem_codes (code, status) VALUES (?, 'available')")->execute([$newCode]); }
            catch (PDOException $e) { if ((int)($e->errorInfo[1] ?? 0) === 1062) throw new RuntimeException('This code already exists in the system'); throw $e; }
            $codeId = (int)$pdo->lastInsertId();
        }
        if ($codeId <= 0) throw new RuntimeException('Choose or enter a redeem code');
        $up = $pdo->prepare("UPDATE redeem_codes SET status = 'assigned', assigned_withdrawal_id = ?, assigned_user_id = ?, assigned_by = ?, assigned_at = UTC_TIMESTAMP()
                             WHERE id = ? AND status = 'available'");
        $up->execute([$wid, $w['user_id'], $adminId, $codeId]);
        if ($up->rowCount() !== 1) throw new RuntimeException('That code is not available');
        if ($w['status'] === 'approved') notify_user($pdo, (int)$w['user_id'], 'Redeem code ready', 'Your Google Play redeem code is ready. Open Withdrawal History to view it.', 'withdrawal');
        $pdo->commit();
        return (int)$w['user_id'];
    } catch (Throwable $e) { if ($pdo->inTransaction()) $pdo->rollBack(); throw $e; }
}

/* ---------- match rewards ---------- */
function prize_map(PDO $pdo, int $matchId): array {
    $st = $pdo->prepare('SELECT position, reward FROM match_prizes WHERE match_id = ?');
    $st->execute([$matchId]);
    $m = [];
    foreach ($st->fetchAll() as $r) $m[(int)$r['position']] = to_cents($r['reward']);
    return $m;
}
// returns [positionCents, killCents, bonusCents, totalCents]
function reward_parts(array $prizes, int $perKillCents, ?int $pos, int $kills, int $bonusCents): array {
    $p = $pos !== null ? ($prizes[$pos] ?? 0) : 0;
    $k = $kills * $perKillCents;
    return [$p, $k, $bonusCents, $p + $k + $bonusCents];
}

// Pays every player once. results_approved + row locks + unique wallet reference make a second run impossible.
function match_approve_results(PDO $pdo, int $matchId, int $adminId): array {
    $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT * FROM matches WHERE id = ? FOR UPDATE');
        $st->execute([$matchId]);
        $m = $st->fetch();
        if (!$m) throw new RuntimeException('Match not found');
        if ((int)$m['results_approved'] === 1) throw new RuntimeException('Results are already approved and paid');
        if ($m['status'] === 'cancelled') throw new RuntimeException('This match was cancelled');

        $prizes = prize_map($pdo, $matchId);
        $perKill = to_cents($m['per_kill_reward']);
        $ps = $pdo->prepare("SELECT p.user_id, r.position, r.kills, r.bonus_reward
                             FROM tournament_participants p
                             LEFT JOIN match_results r ON r.match_id = p.match_id AND r.user_id = p.user_id
                             WHERE p.match_id = ? AND p.status = 'joined' FOR UPDATE");
        $ps->execute([$matchId]);
        $players = $ps->fetchAll();
        if (!$players) throw new RuntimeException('No players joined this match');

        $desc = $m['name'] . ' (' . $m['match_code'] . ')';
        $paid = [];
        foreach ($players as $p) {
            $uid = (int)$p['user_id'];
            $pos = $p['position'] !== null ? (int)$p['position'] : null;
            $kills = (int)($p['kills'] ?? 0);
            [$pr, $kr, $br, $tot] = reward_parts($prizes, $perKill, $pos, $kills, to_cents($p['bonus_reward'] ?? 0));
            $ref = ['reference_type' => 'match', 'reference_id' => $matchId, 'admin_id' => $adminId];
            if ($pr > 0) wallet_apply($pdo, $uid, 'winning', 'credit', $pr / 100, $ref + ['description' => 'Position #' . $pos . ' prize - ' . $desc]);
            if ($kr > 0) wallet_apply($pdo, $uid, 'kill_reward', 'credit', $kr / 100, $ref + ['description' => 'Kill reward (' . $kills . ' kills) - ' . $desc]);
            if ($br > 0) wallet_apply($pdo, $uid, 'bonus', 'credit', $br / 100, $ref + ['description' => 'Bonus - ' . $desc]);

            $pdo->prepare('INSERT INTO match_results (match_id, user_id, position, kills, position_reward, kill_reward, bonus_reward, total_reward, reward_credited, credited_at)
                           VALUES (?,?,?,?,?,?,?,?,1,UTC_TIMESTAMP())
                           ON DUPLICATE KEY UPDATE position = VALUES(position), kills = VALUES(kills), position_reward = VALUES(position_reward),
                             kill_reward = VALUES(kill_reward), bonus_reward = VALUES(bonus_reward), total_reward = VALUES(total_reward),
                             reward_credited = 1, credited_at = UTC_TIMESTAMP()')
                ->execute([$matchId, $uid, $pos, $kills, fmt_cents($pr), fmt_cents($kr), fmt_cents($br), fmt_cents($tot)]);
            $pdo->prepare('UPDATE user_profiles SET total_matches = total_matches + 1, total_wins = total_wins + ?, total_kills = total_kills + ?,
                           total_winning_coins = total_winning_coins + ? WHERE user_id = ?')
                ->execute([$pos === 1 ? 1 : 0, $kills, fmt_cents($tot), $uid]);
            leaderboard_record($pdo, $uid, $tot / 100, $kills, $pos === 1);
            if ($tot > 0) {
                notify_user($pdo, $uid, 'Match result: you won!', 'You won ' . fmt_cents($tot) . ' coins in ' . $desc . '.', 'winning', ['match_id' => $matchId, 'tournament_id' => (int)$m['tournament_id']]);
                $paid[$uid] = fmt_cents($tot);
            }
        }
        $pdo->prepare("UPDATE matches SET results_approved = 1, results_approved_at = UTC_TIMESTAMP(), status = 'completed' WHERE id = ?")->execute([$matchId]);
        $open = $pdo->prepare("SELECT COUNT(*) FROM matches WHERE tournament_id = ? AND status NOT IN ('completed','cancelled')");
        $open->execute([$m['tournament_id']]);
        if ((int)$open->fetchColumn() === 0) $pdo->prepare("UPDATE tournaments SET status = 'completed' WHERE id = ?")->execute([$m['tournament_id']]);
        $pdo->commit();
        return $paid;
    } catch (Throwable $e) { if ($pdo->inTransaction()) $pdo->rollBack(); throw $e; }
}

// Cancels a match and refunds every entry fee once.
function match_cancel_refund(PDO $pdo, int $matchId, int $adminId): array {
    $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT * FROM matches WHERE id = ? FOR UPDATE');
        $st->execute([$matchId]);
        $m = $st->fetch();
        if (!$m) throw new RuntimeException('Match not found');
        if ($m['status'] === 'cancelled') throw new RuntimeException('Match is already cancelled');
        if ((int)$m['results_approved'] === 1 || $m['status'] === 'completed') throw new RuntimeException('A completed match cannot be cancelled');
        $ps = $pdo->prepare("SELECT id, user_id, entry_fee_paid FROM tournament_participants WHERE match_id = ? AND status = 'joined' FOR UPDATE");
        $ps->execute([$matchId]);
        $users = [];
        foreach ($ps->fetchAll() as $p) {
            if (to_cents($p['entry_fee_paid']) > 0) {
                wallet_apply($pdo, (int)$p['user_id'], 'refund', 'credit', $p['entry_fee_paid'], [
                    'description' => 'Refund - match cancelled: ' . $m['name'], 'reference_type' => 'match_refund', 'reference_id' => $matchId, 'admin_id' => $adminId,
                ]);
            }
            $pdo->prepare("UPDATE tournament_participants SET status = 'refunded' WHERE id = ?")->execute([$p['id']]);
            notify_user($pdo, (int)$p['user_id'], 'Match cancelled', 'The match ' . $m['name'] . ' was cancelled. Your entry fee has been refunded.', 'tournament', ['match_id' => $matchId]);
            $users[] = (int)$p['user_id'];
        }
        $pdo->prepare("UPDATE matches SET status = 'cancelled' WHERE id = ?")->execute([$matchId]);
        $pdo->commit();
        return $users;
    } catch (Throwable $e) { if ($pdo->inTransaction()) $pdo->rollBack(); throw $e; }
}
