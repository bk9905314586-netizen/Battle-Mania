<?php
// Public. The Flutter app calls this first (before login): name, logo, splash image, maintenance flag.
require_once __DIR__ . '/../../bootstrap.php';
require_method('GET');
json_ok([
    'app_name' => get_setting('app_name', 'BATTLE MANIA'),
    'logo_url' => file_url(get_setting('app_logo', '') ?: null),
    'splash_url' => file_url(get_setting('splash_image', '') ?: null),
    'maintenance' => get_setting('maintenance_mode', '0') === '1',
    'support_email' => get_setting('support_email', ''),
    'support_phone' => get_setting('support_phone', ''),
]);
