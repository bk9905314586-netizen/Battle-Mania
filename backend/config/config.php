<?php
define('DB_HOST', getenv('DB_HOST') ?: 'mysql-12afc69b-bk9905314586-605e.i.aivencloud.com');
define('DB_PORT', (int)(getenv('DB_PORT') ?: 24364));
define('DB_NAME', getenv('DB_NAME') ?: 'defaultdb');
define('DB_USER', getenv('DB_USER') ?: 'avnadmin');
define('DB_PASS', getenv('DB_PASS') ?: '');
