<?php
// Call at the top of every protected API. Returns ['id'=>..,'username'=>..,'token_id'=>..]
function require_user(): array {
    $token = bearer_token();
    if (!$token) json_error('Please login to continue', 401, 'unauthorized');
    $st = db()->prepare(
        'SELECT t.id AS token_id, u.id, u.username, u.status
         FROM auth_tokens t JOIN users u ON u.id = t.user_id
         WHERE t.token_hash = ? AND t.revoked = 0 AND t.expires_at > UTC_TIMESTAMP() LIMIT 1'
    );
    $st->execute([hash('sha256', $token)]);
    $u = $st->fetch();
    if (!$u) json_error('Session expired. Please login again', 401, 'unauthorized');
    if ($u['status'] !== 'active') json_error('Your account has been blocked', 403, 'account_blocked');
    check_maintenance();
    return ['id' => (int)$u['id'], 'username' => $u['username'], 'token_id' => (int)$u['token_id']];
}
