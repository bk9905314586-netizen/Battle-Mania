<?php
function db(): PDO {
    static $pdo = null;
    if ($pdo instanceof PDO) return $pdo;
    $host = getenv('DB_HOST') ?: 'mysql-12afc69b-bk9905314586-605e.i.aivencloud.com';
    $port = (int)(getenv('DB_PORT') ?: 24364);
    $db   = getenv('DB_NAME') ?: 'defaultdb';
    $user = getenv('DB_USER') ?: 'avnadmin';
    $pass = getenv('DB_PASS') ?: '';
    $dsn  = "mysql:host=$host;port=$port;dbname=$db;charset=utf8mb4";
    try {
        $pdo = new PDO($dsn, $user, $pass, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT => false,
        ]);
        return $pdo;
    } catch (Throwable $e) {
        json_error('DB Error: ' . $e->getMessage(), 500, 'server_error');
    }
}
