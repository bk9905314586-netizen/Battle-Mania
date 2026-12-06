<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
check_maintenance();
rate_limit('register', client_ip(), 10, 3600);

$first = str_in('first_name', 50);
$last  = str_in('last_name', 50);
$user  = str_in('username', 30);
$mobile = norm_mobile(str_in('mobile', 20));
$email = strtolower(str_in('email', 150));
$promo = strtoupper(str_in('promo_code', 30));
$pass  = raw_in('password');
$conf  = raw_in('confirm_password');

$e = [];
if (!valid_name($first)) $e['first_name'] = 'Enter a valid first name';
if (!valid_name($last))  $e['last_name']  = 'Enter a valid last name';
if (!valid_username($user)) $e['username'] = 'Username must be 3-20 letters, numbers or underscore';
if (!valid_mobile($mobile)) $e['mobile'] = 'Enter a valid 10-digit Indian mobile number';
if (!valid_email($email))   $e['email']  = 'Enter a valid email address';
if ($err = password_error($pass)) $e['password'] = $err;
elseif ($pass !== $conf) $e['confirm_password'] = 'Passwords do not match';
if ($e) json_error('Please correct the highlighted fields', 422, 'validation_error', $e);

$pdo = db();

// Friendly duplicate check (the database unique keys are the final guard)
$st = $pdo->prepare('SELECT username, mobile, email FROM users WHERE username = ? OR mobile = ? OR email = ?');
$st->execute([$user, $mobile, $email]);
$dup = [];
foreach ($st->fetchAll() as $r) {
    if (strcasecmp($r['username'], $user) === 0) $dup['username'] = 'This username is already taken';
    if ($r['mobile'] === $mobile)                $dup['mobile']   = 'This mobile number is already registered';
    if (strcasecmp($r['email'], $email) === 0)   $dup['email']    = 'This email is already registered';
}
if ($dup) json_error('Account already exists', 409, 'duplicate', $dup);

// Optional promo code check (re-checked with a lock inside the transaction)
$promoRow = null;
if ($promo !== '') {
    $ps = $pdo->prepare('SELECT * FROM promo_codes WHERE code = ?');
    $ps->execute([$promo]);
    $promoRow = $ps->fetch();
    $ok = $promoRow && (int)$promoRow['is_active'] === 1
        && (!$promoRow['expires_at'] || strtotime($promoRow['expires_at'] . ' UTC') > time())
        && ($promoRow['global_limit'] === null || (int)$promoRow['used_count'] < (int)$promoRow['global_limit']);
    if (!$ok) json_error('Invalid or expired promo code', 422, 'validation_error', ['promo_code' => 'Invalid or expired promo code']);
}

$hash = password_hash($pass, PASSWORD_DEFAULT);
$userId = 0;
try {
    $pdo->beginTransaction();
    $pdo->prepare('INSERT INTO users (player_id, first_name, last_name, username, mobile, email, password_hash, promo_code_used)
                   VALUES (?,?,?,?,?,?,?,?)')
        ->execute([generate_player_id($pdo), $first, $last, $user, $mobile, $email, $hash, $promoRow ? $promo : null]);
    $userId = (int)$pdo->lastInsertId();
    $pdo->prepare('INSERT INTO user_profiles (user_id) VALUES (?)')->execute([$userId]);
    $pdo->prepare('INSERT INTO wallets (user_id) VALUES (?)')->execute([$userId]);

    if ($promoRow) {
        $ls = $pdo->prepare('SELECT * FROM promo_codes WHERE id = ? FOR UPDATE');
        $ls->execute([$promoRow['id']]);
        $p = $ls->fetch();
        if ($p['global_limit'] !== null && (int)$p['used_count'] >= (int)$p['global_limit']) {
            throw new WalletException('promo_exhausted');
        }
        $pdo->prepare('UPDATE promo_codes SET used_count = used_count + 1 WHERE id = ?')->execute([$p['id']]);
        $pdo->prepare('INSERT INTO promo_code_usage (promo_id, user_id, bonus_coins) VALUES (?,?,?)')
            ->execute([$p['id'], $userId, $p['bonus_coins']]);
        wallet_apply($pdo, $userId, 'promo_bonus', 'credit', $p['bonus_coins'],
            ['description' => 'Promo code ' . $promo, 'reference_type' => 'promo', 'reference_id' => (int)$p['id']]);
    }

    $signup = (float)get_setting('signup_bonus', '0');
    if ($signup > 0) {
        wallet_apply($pdo, $userId, 'bonus', 'credit', $signup,
            ['description' => 'Signup bonus', 'reference_type' => 'signup', 'reference_id' => $userId]);
    }
    $pdo->commit();
} catch (PDOException $ex) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    if ((int)($ex->errorInfo[1] ?? 0) === 1062) {
        $m = $ex->getMessage();
        $f = strpos($m, 'username') !== false ? 'username' : (strpos($m, 'mobile') !== false ? 'mobile' : 'email');
        json_error('Account already exists', 409, 'duplicate', [$f => 'This ' . $f . ' is already registered']);
    }
    throw $ex;
} catch (WalletException $ex) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    json_error('Invalid or expired promo code', 422, 'validation_error', ['promo_code' => 'Invalid or expired promo code']);
}

// Auto-login after registration
json_ok(['token' => issue_token($userId), 'user' => user_payload($userId)], 'Registration successful');
