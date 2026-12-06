<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
$u = require_user();
$b = db()->prepare('SELECT balance FROM wallets WHERE user_id = ?');
$b->execute([$u['id']]);
json_ok([
    'balance' => (float)$b->fetchColumn(),
    'min_withdrawal' => (float)get_setting('min_withdrawal', '50'),
    'max_withdrawal' => (float)get_setting('max_withdrawal', '5000'),
    'charge_type' => get_setting('withdrawal_charge_type', 'percent'),
    'charge' => (float)get_setting('withdrawal_charge', '0'),
    'methods' => [
        'bank' => get_setting('withdraw_bank_enabled', '1') === '1',
        'upi' => get_setting('withdraw_upi_enabled', '1') === '1',
        'google_play' => get_setting('withdraw_gplay_enabled', '1') === '1',
    ],
]);
