<?php
define('DB_HOST', getenv('DB_HOST') ?: 'mysql-12afc69b-bk9905314586-605e.i.aivencloud.com:24364');
define('DB_NAME', getenv('DB_NAME') ?: 'defaultdb');
define('DB_USER', getenv('DB_USER') ?: 'avnadmin');
define('DB_PASS', getenv('DB_PASS') ?: '');
define('BASE_URL', 'https://battlemania-api.onrender.com/');
define('TOKEN_TTL_DAYS', 30);
define('APP_DEBUG', false);
define('UPLOAD_DIR', __DIR__ . '/../uploads/');
define('UPLOAD_URL', 'https://battlemania-api.onrender.com/uploads/');
define('MAX_UPLOAD_BYTES', 5 * 1024 * 1024);
