<?php
function withdraw_charge_cents(int $amountCents): int {
    $type = get_setting('withdrawal_charge_type', 'percent');
    $val  = (float)get_setting('withdrawal_charge', '0');
    return $type === 'flat' ? to_cents($val) : (int)round($amountCents * $val / 100);
}
function mask_account(?string $n): ?string {
    if (!$n) return null;
    $len = strlen($n);
    return $len <= 4 ? $n : str_repeat('*', $len - 4) . substr($n, -4);
}
