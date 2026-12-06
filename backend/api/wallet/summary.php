<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
$st = db()->prepare('SELECT balance, total_deposited, total_withdrawn, total_winnings FROM wallets WHERE user_id = ?');
$st->execute([$u['id']]);
$w = $st->fetch();
if (!$w) json_error('Wallet not found', 404, 'wallet_not_found');
json_ok([
    'balance'         => (float)$w['balance'],
    'total_deposited' => (float)$w['total_deposited'],
    'total_withdrawn' => (float)$w['total_withdrawn'],
    'total_winnings'  => (float)$w['total_winnings'],
    'min_deposit'     => (float)get_setting('min_deposit', '10'),
    'max_deposit'     => (float)get_setting('max_deposit', '10000'),
    'min_withdrawal'  => (float)get_setting('min_withdrawal', '50'),
    'max_withdrawal'  => (float)get_setting('max_withdrawal', '5000'),
]);
