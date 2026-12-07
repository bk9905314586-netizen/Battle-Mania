<?php
require_once __DIR__ . '/inc/init.php';
require_admin(['super_admin']);
$text = ['app_name', 'support_email', 'support_phone', 'upi_id'];
$nums = ['min_deposit', 'max_deposit', 'min_withdrawal', 'max_withdrawal', 'withdrawal_charge', 'coin_to_rupee_rate', 'signup_bonus', 'referral_bonus_referrer', 'referral_bonus_new'];
$checks = ['withdraw_bank_enabled', 'withdraw_upi_enabled', 'withdraw_gplay_enabled', 'maintenance_mode', 'referral_enabled'];
$longs = ['redeem_instructions', 'terms_conditions', 'privacy_policy', 'about_us'];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $v = [];
    foreach ($text as $k) $v[$k] = post_str($k, 200);
    foreach ($nums as $k) $v[$k] = (string)max(0, round((float)($_POST[$k] ?? 0), 2));
    foreach ($checks as $k) $v[$k] = isset($_POST[$k]) ? '1' : '0';
    foreach ($longs as $k) $v[$k] = mb_substr((string)($_POST[$k] ?? ''), 0, 50000);
    $v['withdrawal_charge_type'] = post_str('withdrawal_charge_type') === 'flat' ? 'flat' : 'percent';
    $rd = post_int('weekly_reset_day'); $v['weekly_reset_day'] = (string)($rd >= 1 && $rd <= 7 ? $rd : 1);
    $err = null;
    foreach (['app_logo' => ['logo', 'logo_link'], 'splash_image' => ['splash', 'splash_link']] as $key => [$field, $linkField]) {
        $img = admin_upload($field, 'branding', $err);
        $link = post_str($linkField, 500);
        if ($img) { delete_upload(get_setting($key, '') ?: null); $v[$key] = $img; }
        elseif ($link !== '') {
            if (!preg_match('#^https?://#i', $link)) $err = 'Image link must start with http:// or https://';
            else { delete_upload(get_setting($key, '') ?: null); $v[$key] = $link; }
        }
    }
    if ($err) flash($err, 'err');
    elseif ($v['support_email'] !== '' && !valid_email($v['support_email'])) flash('Enter a valid support email', 'err');
    elseif ((float)$v['min_deposit'] > (float)$v['max_deposit'] || (float)$v['min_withdrawal'] > (float)$v['max_withdrawal']) flash('Minimum cannot be more than maximum', 'err');
    elseif ($v['withdrawal_charge_type'] === 'percent' && (float)$v['withdrawal_charge'] >= 100) flash('Charge percentage must be below 100', 'err');
    else {
        $st = db()->prepare('INSERT INTO app_settings (setting_key, setting_value) VALUES (?,?) ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value)');
        foreach ($v as $k => $val) $st->execute([$k, $val]);
        admin_log('settings.update'); flash('Settings saved');
    }
    redirect('settings.php');
}
$g = fn($k, $d = '') => get_setting($k, $d);
page_head('App Settings');
echo '<form method="post" enctype="multipart/form-data">' . csrf_field() . '<div class="card"><h3>General</h3><div class="cols">' . f_input('App name', 'app_name', $g('app_name', 'BATTLE MANIA')) .
     f_input('Support email', 'support_email', $g('support_email'), 'email') . f_input('Support phone', 'support_phone', $g('support_phone')) . f_input('Default UPI ID', 'upi_id', $g('upi_id')) .
     f_input('App logo (image)', 'logo', '', 'file', 'accept="image/*"') . f_input('Splash screen image', 'splash', '', 'file', 'accept="image/*"') .
     f_input('...or App logo LINK (https://...)', 'logo_link', (strpos($g('app_logo'), 'http') === 0 ? $g('app_logo') : ''), 'url') .
     f_input('...or Splash image LINK (https://...)', 'splash_link', (strpos($g('splash_image'), 'http') === 0 ? $g('splash_image') : ''), 'url') . '</div>' .
     '<label><input type="checkbox" name="maintenance_mode" value="1" ' . ($g('maintenance_mode', '0') === '1' ? 'checked' : '') . '> Maintenance mode (blocks the app for everyone)</label></div>' .
     '<div class="card"><h3>Coins, deposit & withdrawal</h3><div class="cols">' . f_input('Coins given per Rs 1 deposited', 'coin_to_rupee_rate', $g('coin_to_rupee_rate', '1'), 'number', 'step="0.01" min="0"') .
     f_input('Minimum deposit', 'min_deposit', $g('min_deposit', '10'), 'number', 'step="0.01"') . f_input('Maximum deposit', 'max_deposit', $g('max_deposit', '10000'), 'number', 'step="0.01"') .
     f_input('Minimum withdrawal', 'min_withdrawal', $g('min_withdrawal', '50'), 'number', 'step="0.01"') . f_input('Maximum withdrawal', 'max_withdrawal', $g('max_withdrawal', '5000'), 'number', 'step="0.01"') .
     f_select('Withdrawal charge type', 'withdrawal_charge_type', ['percent' => 'Percent (%)', 'flat' => 'Flat coins'], $g('withdrawal_charge_type', 'percent')) . f_input('Withdrawal charge', 'withdrawal_charge', $g('withdrawal_charge', '0'), 'number', 'step="0.01" min="0"') .
     f_input('Signup bonus coins', 'signup_bonus', $g('signup_bonus', '0'), 'number', 'step="0.01" min="0"') .
     f_select('Weekly leaderboard starts on', 'weekly_reset_day', [1 => 'Monday', 2 => 'Tuesday', 3 => 'Wednesday', 4 => 'Thursday', 5 => 'Friday', 6 => 'Saturday', 7 => 'Sunday'], $g('weekly_reset_day', '1')) . '</div>' .
     '<label><input type="checkbox" name="withdraw_bank_enabled" value="1" ' . ($g('withdraw_bank_enabled', '1') === '1' ? 'checked' : '') . '> Bank transfer withdrawal</label>' .
     '<label><input type="checkbox" name="withdraw_upi_enabled" value="1" ' . ($g('withdraw_upi_enabled', '1') === '1' ? 'checked' : '') . '> UPI withdrawal</label>' .
     '<label><input type="checkbox" name="withdraw_gplay_enabled" value="1" ' . ($g('withdraw_gplay_enabled', '1') === '1' ? 'checked' : '') . '> Google Play redeem code withdrawal</label></div>' .
     '<div class="card"><h3>Refer & Earn</h3><div class="cols">' . f_input('Coins for the friend who shares the code', 'referral_bonus_referrer', $g('referral_bonus_referrer', '10'), 'number', 'step="0.01" min="0"') .
     f_input('Coins for the new user who uses the code', 'referral_bonus_new', $g('referral_bonus_new', '5'), 'number', 'step="0.01" min="0"') . '</div>' .
     '<label><input type="checkbox" name="referral_enabled" value="1" ' . ($g('referral_enabled', '1') === '1' ? 'checked' : '') . '> Referral system ON (bonus coins are playable deposit coins)</label></div>' .
     '<div class="card"><h3>Pages</h3>' . f_text('Redeem code instructions (shown to users)', 'redeem_instructions', $g('redeem_instructions'), 3) . f_text('Terms & Conditions', 'terms_conditions', $g('terms_conditions'), 8) .
     f_text('Privacy Policy', 'privacy_policy', $g('privacy_policy'), 8) . f_text('About Us', 'about_us', $g('about_us'), 5) . '</div><button class="btn">Save settings</button></form>';
page_foot();
