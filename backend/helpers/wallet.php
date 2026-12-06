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
 * The ONLY function that may change a wallet balance.
 * Locks the wallet row, checks balance, updates it and writes a transaction record.
 * Safe to call inside an existing transaction, or on its own.
 *
 * $opt: description, reference_type, reference_id, reason, admin_id, status
 * Duplicate (user, type, reference_type, reference_id) is rejected by the database.
 */
function wallet_apply(PDO $pdo, int $userId, string $type, string $direction, $amount, array $opt = []): array {
    $cents = to_cents($amount);
    if ($cents <= 0) throw new WalletException('invalid_amount');
    if (!in_array($direction, ['credit', 'debit'], true)) throw new WalletException('invalid_direction');

    $own = !$pdo->inTransaction();
    if ($own) $pdo->beginTransaction();
    try {
        $st = $pdo->prepare('SELECT balance FROM wallets WHERE user_id = ? FOR UPDATE');
        $st->execute([$userId]);
        $bal = $st->fetchColumn();
        if ($bal === false) throw new WalletException('wallet_not_found');

        $before = to_cents($bal);
        $after  = $direction === 'credit' ? $before + $cents : $before - $cents;
        if ($after < 0) throw new WalletException('insufficient_balance');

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
            'UPDATE wallets SET balance = ?, total_deposited = total_deposited + ?, total_winnings = total_winnings + ?
             WHERE user_id = ?'
        )->execute([fmt_cents($after), fmt_cents($addDeposit), fmt_cents($addWin), $userId]);

        if ($own) $pdo->commit();
        return ['txn_id' => $txnId, 'balance_before' => fmt_cents($before), 'balance_after' => fmt_cents($after)];
    } catch (Throwable $e) {
        if ($own && $pdo->inTransaction()) $pdo->rollBack();
        throw $e;
    }
}
