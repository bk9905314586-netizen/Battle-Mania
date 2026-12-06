<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();

$first = str_in('first_name', 50);
$last  = str_in('last_name', 50);
$ffUid = str_in('free_fire_uid', 20);
$ffName = str_in('free_fire_name', 50);
$lang  = str_in('language', 2);

$e = [];
if (!valid_name($first)) $e['first_name'] = 'Enter a valid first name';
if (!valid_name($last))  $e['last_name']  = 'Enter a valid last name';
if ($ffUid !== '' && !preg_match('/^[0-9]{5,20}$/', $ffUid)) $e['free_fire_uid'] = 'Enter a valid Free Fire UID';
if ($lang !== '' && !in_array($lang, ['en', 'hi'], true)) $e['language'] = 'Invalid language';
if ($e) json_error('Please correct the highlighted fields', 422, 'validation_error', $e);

$pdo = db();
$pdo->beginTransaction();
$pdo->prepare('UPDATE users SET first_name = ?, last_name = ? WHERE id = ?')->execute([$first, $last, $u['id']]);
$pdo->prepare('UPDATE user_profiles SET free_fire_uid = ?, free_fire_name = ?, language = COALESCE(NULLIF(?, \'\'), language) WHERE user_id = ?')
    ->execute([$ffUid ?: null, $ffName ?: null, $lang, $u['id']]);
$pdo->commit();
json_ok(['user' => user_payload($u['id'])], 'Profile updated');
