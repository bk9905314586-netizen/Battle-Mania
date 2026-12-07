<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
$pdo = db();

$c = $pdo->prepare('SELECT referral_code FROM users WHERE id = ?');
$c->execute([$u['id']]);
$code = $c->fetchColumn();
if (!$code) {   // accounts created before referrals existed
    $code = generate_referral_code($pdo);
    $pdo->prepare('UPDATE users SET referral_code = ? WHERE id = ?')->execute([$code, $u['id']]);
}
$s = $pdo->prepare('SELECT COUNT(*) AS n, COALESCE(SUM(reward_referrer), 0) AS coins FROM referrals WHERE referrer_id = ?');
$s->execute([$u['id']]);
$tot = $s->fetch();
$l = $pdo->prepare('SELECT r.reward_referrer, r.created_at, u.username FROM referrals r JOIN users u ON u.id = r.referred_id WHERE r.referrer_id = ? ORDER BY r.id DESC LIMIT 50');
$l->execute([$u['id']]);
json_ok([
    'code' => $code,
    'enabled' => get_setting('referral_enabled', '1') === '1',
    'bonus_referrer' => (float)get_setting('referral_bonus_referrer', '0'),
    'bonus_new' => (float)get_setting('referral_bonus_new', '0'),
    'total_referrals' => (int)$tot['n'],
    'total_coins' => (float)$tot['coins'],
    'items' => array_map(fn($r) => ['username' => $r['username'], 'reward' => (float)$r['reward_referrer'], 'date' => iso_date($r['created_at'])], $l->fetchAll()),
]);
