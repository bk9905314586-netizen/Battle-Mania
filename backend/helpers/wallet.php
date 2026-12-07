<?php
class WalletException extends RuntimeException {
    public string $errCode;
    public function __construct(string $errCode, string $message = '') {
        parent::__construct($message ?: $errCode);
        $this->errCode = $errCode;
    }
}

function to_cents($v): int { return (int)round(((float)$v) * 100); }
function fmt_cents(int $c): string { return number_format($c / 100, 2, '.', ''); }

/**
 * A wallet has two buckets:
 *   deposit coins  - used to join matches (cannot be withdrawn)
 *   winning coins  - prizes, kill rewards, match bonus (can be withdrawn; cannot be used to join)
 * balance = deposit + winning.  wallets.winning_balance stores the winning part.
 */
function wallet_bucket(string $type, string $direction, array $opt): string {
    if (!empty($opt['bucket'])) return $opt['bucket'] === 'winning' ? 'winning' : 'deposit';
    if ($direction === 'credit') {
        if (in_array($type, ['winning', 'kill_reward', 'bonus'], true)) return 'winning';
        if ($type === 'refund' && ($opt['reference_type'] ?? '') === 'withdrawal_refund') return 'winning';
        return 'deposit';
    }
    return $type === 'withdrawal' ? 'winning' : 'deposit';
}

/**
 * The ONLY function that may change a wallet balance.
 * $opt: bucket, description, reference_type, reference_id, reason, admin_id, status
 */
function wallet_apply(PDO $pdo, int $userId, string $type, string $direction, $amount, array $opt = []): array {
    $cents = to_cents($amount);
    if ($cents <= 0) throw new WalletException('invalid_amount');
    if (!in_array($direction, ['credit', 'debit'], true)) throw new WalletException('invalid_direction');
    $bucket = wallet_bucket($type, $direction, $opt);

    $own = !$pdo->inTransaction();
    if ($own) $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT balance, winning_balance FROM wallets WHERE user_id = ? FOR UPDATE');
        $st->execute([$userId]);
        $w = $st->fetch();
        if (!$w) throw new WalletException('wallet_not_found');

        $before = to_cents($w['balance']);
        $win    = to_cents($w['winning_balance']);
        $dep    = $before - $win;

        if ($direction === 'credit') {
            $after = $before + $cents;
            if ($bucket === 'winning') $win += $cents;
        } else {
            if ($bucket === 'winning') {
                if ($win < $cents) throw new WalletException('insufficient_winning');
                $win -= $cents;
            } else {
                if ($dep < $cents) throw new WalletException('insufficient_balance');
            }
            $after = $before - $cents;
        }

        $txnId = gen_ref('TXN');
        try {
            $pdo->prepare(
                'INSERT INTO wallet_transactions
                 (txn_id, user_id, type, direction, amount, balance_before, balance_after, status,
                  description, reference_type, reference_id, reason, admin_id)
                 VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)'
            )->execute([
                $txnId, $userId, $type, $direction, fmt_cents($cents), fmt_cents($before), fmt_cents($after),
                $opt['status'] ?? 'success', $opt['description'] ?? null,
                $opt['reference_type'] ?? null, $opt['reference_id'] ?? null,
                $opt['reason'] ?? null, $opt['admin_id'] ?? null,
            ]);
        } catch (PDOException $e) {
            if ((int)($e->errorInfo[1] ?? 0) === 1062) throw new WalletException('duplicate_transaction');
            throw $e;
        }

        $addDeposit = ($direction === 'credit' && $type === 'deposit') ? $cents : 0;
        $addWin     = ($direction === 'credit' && in_array($type, ['winning', 'kill_reward'], true)) ? $cents : 0;
        $pdo->prepare(
            'UPDATE wallets SET balance = ?, winning_balance = ?, total_deposited = total_deposited + ?, total_winnings = total_winnings + ?
             WHERE user_id = ?'
        )->execute([fmt_cents($after), fmt_cents($win), fmt_cents($addDeposit), fmt_cents($addWin), $userId]);

        if ($own) $pdo->commit();
        return ['txn_id' => $txnId, 'balance_before' => fmt_cents($before), 'balance_after' => fmt_cents($after),
                'winning_after' => fmt_cents($win), 'deposit_after' => fmt_cents($after - $win)];
    } catch (Throwable $e) {
        if ($own && $pdo->inTransaction()) $pdo->rollBack();
        throw $e;
    }
}
