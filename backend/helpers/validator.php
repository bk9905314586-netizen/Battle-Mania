<?php
function norm_mobile(string $m): string {
    $m = preg_replace('/\D/', '', $m);
    if (strlen($m) === 12 && strpos($m, '91') === 0) $m = substr($m, 2);
    if (strlen($m) === 11 && $m[0] === '0') $m = substr($m, 1);
    return $m;
}
function valid_mobile(string $m): bool { return (bool)preg_match('/^[6-9][0-9]{9}$/', $m); }
function valid_email(string $e): bool  { return strlen($e) <= 150 && filter_var($e, FILTER_VALIDATE_EMAIL) !== false; }
function valid_username(string $u): bool { return (bool)preg_match('/^[A-Za-z0-9_]{3,20}$/', $u); }
function valid_name(string $n): bool { return (bool)preg_match('/^[\p{L} .\'-]{1,50}$/u', $n); }
function password_error(string $p): ?string {
    if (strlen($p) < 8)  return 'Password must be at least 8 characters';
    if (strlen($p) > 72) return 'Password is too long (max 72 characters)';
    if (!preg_match('/[A-Za-z]/', $p) || !preg_match('/[0-9]/', $p)) return 'Password must contain letters and numbers';
    return null;
}
