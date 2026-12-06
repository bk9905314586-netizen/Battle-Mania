<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
rate_limit('promo', (string)$u['id'], 10, 3600);
$code = strtoupper(str_in('code', 30));
if ($code === '') json_error('Enter a promo code', 422, 'validation_error');

$pdo = db();
try {
    $pdo->beginTransaction();
    $st = $pdo->prepare('SELECT * FROM promo_codes WHERE code = ? FOR UPDATE');   // lock: limits can't be beaten by parallel requests
    $st->execute([$code]);
    $p = $st->fetch();
    $valid = $p && (int)$p['is_active'] === 1
        && (!$p['expires_at'] || strtotime($p['expires_at'] . ' UTC') > time())
        && ($p['global_limit'] === null || (int)$p['used_count'] < (int)$p['global_limit']);
    if (!$valid) { $pdo->rollBack(); json_error('Invalid or expired promo code', 422, 'invalid_promo'); }

    $cnt = $pdo->prepare('SELECT COUNT(*) FROM promo_code_usage WHERE promo_id = ? AND user_id = ?');
    $cnt->execute([$p['id'], $u['id']]);
    if ((int)$cnt->fetchColumn() >= (int)$p['per_user_limit']) { $pdo->rollBack(); json_error('You have already used this promo code', 409, 'promo_already_used'); }

    $pdo->prepare('INSERT INTO promo_code_usage (promo_id, user_id, bonus_coins) VALUES (?,?,?)')->execute([$p['id'], $u['id'], $p['bonus_coins']]);
    $usageId = (int)$pdo->lastInsertId();
    $pdo->prepare('UPDATE promo_codes SET used_count = used_count + 1 WHERE id = ?')->execute([$p['id']]);
    $w = wallet_apply($pdo, $u['id'], 'promo_bonus', 'credit', $p['bonus_coins'], [
        'description' => 'Promo code ' . $code, 'reference_type' => 'promo', 'reference_id' => $usageId,
    ]);
    $pdo->commit();
} catch (WalletException $e) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    throw $e;
}
json_ok(['bonus_coins' => (float)$p['bonus_coins'], 'wallet_balance' => (float)$w['balance_after']], 'Promo code applied');
