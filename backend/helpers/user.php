<?php
function get_setting(string $key, $default = null) {
    static $all = null;
    if ($all === null) {
        $all = db()->query('SELECT setting_key, setting_value FROM app_settings')->fetchAll(PDO::FETCH_KEY_PAIR);
    }
    return $all[$key] ?? $default;
}

function check_maintenance(): void {
    if (get_setting('maintenance_mode', '0') === '1') {
        json_error('App is under maintenance. Please try again later.', 503, 'maintenance');
    }
}

function avatar_url(?string $path): ?string {
    if (!$path) return null;
    if (preg_match('#^https?://#i', $path)) return $path;   // admin pasted a full link
    return BASE_URL . ltrim($path, '/');
}

// Room ID/password are shown only to players who joined the match.
// If the admin set a release time they appear at that time; with no release time they appear straight away.
function room_info(array $m, bool $joined): array {
    $has = $m['room_id'] !== null && $m['room_id'] !== '';
    $due = empty($m['room_release_at']) || strtotime($m['room_release_at'] . ' UTC') <= time();
    $vis = $joined && $has && $due;
    return [
        'room_visible' => $vis,
        'room_release_at' => iso_date($m['room_release_at'] ?? null),
        'room_id' => $vis ? $m['room_id'] : null,
        'room_password' => $vis ? ($m['room_password'] ?? null) : null,
    ];
}

function generate_referral_code(PDO $pdo): string {
    $st = $pdo->prepare('SELECT 1 FROM users WHERE referral_code = ?');
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    for ($i = 0; $i < 20; $i++) {
        $c = '';
        for ($j = 0; $j < 8; $j++) $c .= $chars[random_int(0, strlen($chars) - 1)];
        $st->execute([$c]);
        if (!$st->fetchColumn()) return $c;
    }
    throw new RuntimeException('Could not generate referral code');
}

function generate_player_id(PDO $pdo): string {
    $st = $pdo->prepare('SELECT 1 FROM users WHERE player_id = ?');
    for ($i = 0; $i < 10; $i++) {
        $id = 'BM' . random_int(10000000, 99999999);
        $st->execute([$id]);
        if (!$st->fetchColumn()) return $id;
    }
    throw new RuntimeException('Could not generate player id');
}

function issue_token(int $userId): string {
    $token = bin2hex(random_bytes(32));
    db()->prepare('INSERT INTO auth_tokens (user_id, token_hash, device_info, ip_address, expires_at) VALUES (?,?,?,?,?)')
        ->execute([
            $userId, hash('sha256', $token), str_in('device', 250) ?: null, client_ip(),
            gmdate('Y-m-d H:i:s', time() + TOKEN_TTL_DAYS * 86400),
        ]);
    return $token;
}

function user_payload(int $userId): array {
    $st = db()->prepare(
        'SELECT u.id, u.player_id, u.first_name, u.last_name, u.username, u.mobile, u.email, u.status, u.created_at,
                p.avatar_path, p.free_fire_uid, p.free_fire_name, p.language,
                p.total_matches, p.total_wins, p.total_kills, p.total_winning_coins, w.balance, w.winning_balance, u.referral_code
         FROM users u
         LEFT JOIN user_profiles p ON p.user_id = u.id
         LEFT JOIN wallets w ON w.user_id = u.id
         WHERE u.id = ?'
    );
    $st->execute([$userId]);
    $r = $st->fetch();
    if (!$r) return [];
    $m = (int)$r['total_matches'];
    $w = (int)$r['total_wins'];
    return [
        'id' => (int)$r['id'], 'player_id' => $r['player_id'],
        'first_name' => $r['first_name'], 'last_name' => $r['last_name'],
        'username' => $r['username'], 'mobile' => $r['mobile'], 'email' => $r['email'],
        'status' => $r['status'], 'registered_at' => iso_date($r['created_at']),
        'avatar_url' => avatar_url($r['avatar_path']),
        'free_fire_uid' => $r['free_fire_uid'], 'free_fire_name' => $r['free_fire_name'],
        'language' => $r['language'],
        'total_matches' => $m, 'total_wins' => $w, 'total_kills' => (int)$r['total_kills'],
        'total_winning_coins' => (float)$r['total_winning_coins'],
        'win_percentage' => $m > 0 ? round($w / $m * 100, 2) : 0.0,
        'wallet_balance' => (float)$r['balance'],
        'winning_balance' => (float)$r['winning_balance'],
        'deposit_balance' => round((float)$r['balance'] - (float)$r['winning_balance'], 2),
        'referral_code' => $r['referral_code'],
    ];
}

function file_url(?string $path): ?string { return avatar_url($path); }
