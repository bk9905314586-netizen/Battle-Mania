<?php
// ============ EDIT THESE VALUES ============
define('DB_HOST', 'localhost');
define('DB_NAME', 'YOUR_DATABASE_NAME');
define('DB_USER', 'YOUR_DATABASE_USER');
define('DB_PASS', 'YOUR_DATABASE_PASSWORD');

// Full URL of this backend folder, with trailing slash (used for image links)
define('BASE_URL', 'https://yourdomain.com/backend/');

// Long random text. Needed once to open setup/create_admin.php
define('SETUP_KEY', 'CHANGE_THIS_TO_A_LONG_RANDOM_TEXT');

define('APP_DEBUG', false);      // keep false on live server
define('TOKEN_TTL_DAYS', 30);    // login stays valid this many days
// ===========================================

define('UPLOAD_DIR', dirname(__DIR__) . '/uploads/');
date_default_timezone_set('UTC');
error_reporting(E_ALL);
ini_set('display_errors', APP_DEBUG ? '1' : '0');
ini_set('log_errors', '1');
