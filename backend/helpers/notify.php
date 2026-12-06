<?php
// ---------- Firebase Cloud Messaging (HTTP v1) ----------
// Optional. To enable push, upload your Firebase service-account JSON OUTSIDE public_html and add to config.php:
//   define('FCM_SERVICE_ACCOUNT_FILE', '/home/youruser/secrets/firebase-service-account.json');
// Without it, notifications are still saved in the database and shown inside the app.
function b64url(string $s): string { return rtrim(strtr(base64_encode($s), '+/', '-_'), '='); }

function fcm_credentials(): ?array {
    static $cache = false;
    if ($cache !== false) return $cache;
    $file = defined('FCM_SERVICE_ACCOUNT_FILE') ? FCM_SERVICE_ACCOUNT_FILE : '';
    if ($file === '' || !is_file($file) || !function_exists('curl_init')) return $cache = null;
    $sa = json_decode((string)file_get_contents($file), true);
    if (!is_array($sa) || empty($sa['private_key']) || empty($sa['client_email']) || empty($sa['project_id'])) return $cache = null;

    $now = time();
    $head = b64url(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
    $claim = b64url(json_encode([
        'iss' => $sa['client_email'], 'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
        'aud' => 'https://oauth2.googleapis.com/token', 'iat' => $now, 'exp' => $now + 3600,
    ]));
    if (!openssl_sign("$head.$claim", $sig, $sa['private_key'], OPENSSL_ALGO_SHA256)) return $cache = null;
    $ch = curl_init('https://oauth2.googleapis.com/token');
    curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 10,
        CURLOPT_POSTFIELDS => http_build_query(['grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer', 'assertion' => "$head.$claim." . b64url($sig)])]);
    $res = json_decode((string)curl_exec($ch), true);
    curl_close($ch);
    if (empty($res['access_token'])) { error_log('FCM token error: ' . json_encode($res)); return $cache = null; }
    return $cache = ['token' => $res['access_token'], 'project' => $sa['project_id']];
}

// Returns number of pushes accepted by FCM. Dead tokens are removed from the database.
function fcm_send(array $fcmTokens, string $title, string $body, array $data = []): int {
    $cred = fcm_credentials();
    if (!$cred || !$fcmTokens) return 0;
    $data = array_map('strval', $data);
    $sent = 0;
    foreach ($fcmTokens as $t) {
        $ch = curl_init('https://fcm.googleapis.com/v1/projects/' . $cred['project'] . '/messages:send');
        curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 10,
            CURLOPT_HTTPHEADER => ['Authorization: Bearer ' . $cred['token'], 'Content-Type: application/json'],
            CURLOPT_POSTFIELDS => json_encode(['message' => ['token' => $t, 'notification' => ['title' => $title, 'body' => $body], 'data' => (object)$data]])]);
        curl_exec($ch);
        $code = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);
        if ($code === 200) $sent++;
        elseif ($code === 404 || $code === 400) db()->prepare('DELETE FROM user_devices WHERE fcm_token = ?')->execute([$t]);
    }
    return $sent;
}

function push_to_users(array $userIds, string $title, string $body, array $data = []): int {
    $userIds = array_values(array_unique(array_map('intval', $userIds)));
    if (!$userIds) return 0;
    $in = implode(',', array_fill(0, count($userIds), '?'));
    $st = db()->prepare("SELECT fcm_token FROM user_devices WHERE user_id IN ($in)");
    $st->execute($userIds);
    return fcm_send($st->fetchAll(PDO::FETCH_COLUMN), $title, $body, $data);
}

// Saves a personal notification in the user's inbox (deposit approved, reward credited, ...).
// Call inside or outside a transaction; send the push AFTER commit with push_to_users().
function notify_user(PDO $pdo, int $userId, string $title, string $message, string $type = 'general', array $ref = []): int {
    $pdo->prepare("INSERT INTO notifications (title, message, type, target, tournament_id, match_id) VALUES (?,?,?,'selected',?,?)")
        ->execute([$title, $message, $type, $ref['tournament_id'] ?? null, $ref['match_id'] ?? null]);
    $nid = (int)$pdo->lastInsertId();
    $pdo->prepare('INSERT INTO user_notifications (notification_id, user_id) VALUES (?,?)')->execute([$nid, $userId]);
    return $nid;
}
