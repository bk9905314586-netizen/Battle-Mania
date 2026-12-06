<?php
function client_ip(): string { return $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0'; }

// Allow at most $max hits per $windowSec seconds for a key. Stops with HTTP 429 if exceeded.
function rate_limit(string $name, string $id, int $max, int $windowSec): void {
    $key = substr($name . ':' . hash('sha256', $id), 0, 100);
    $pdo = db();
    $pdo->prepare(
        'INSERT INTO rate_limits (rate_key, hits, window_start) VALUES (?, 1, UTC_TIMESTAMP())
         ON DUPLICATE KEY UPDATE
           hits = IF(window_start < (UTC_TIMESTAMP() - INTERVAL ? SECOND), 1, hits + 1),
           window_start = IF(window_start < (UTC_TIMESTAMP() - INTERVAL ? SECOND), UTC_TIMESTAMP(), window_start)'
    )->execute([$key, $windowSec, $windowSec]);
    $st = $pdo->prepare('SELECT hits FROM rate_limits WHERE rate_key = ?');
    $st->execute([$key]);
    if ((int)$st->fetchColumn() > $max) {
        json_error('Too many attempts. Please try again later.', 429, 'rate_limited');
    }
}

function gen_ref(string $prefix): string {
    return $prefix . strtoupper(bin2hex(random_bytes(7)));
}

function bearer_token(): ?string {
    $h = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if ($h === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $k => $v) if (strtolower($k) === 'authorization') { $h = $v; break; }
    }
    return preg_match('/^Bearer\s+([A-Fa-f0-9]{64})$/', $h, $m) ? strtolower($m[1]) : null;
}
