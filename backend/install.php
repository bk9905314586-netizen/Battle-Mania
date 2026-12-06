<?php
// One-time web installer: saves your database details into config/config.php,
// imports database.sql, and creates your admin account. It locks itself afterwards.
// DELETE this file from the server when it says "Installed".
error_reporting(E_ALL);
ini_set('display_errors', '0');
header('X-Frame-Options: DENY');
header('Content-Type: text/html; charset=utf-8');

function h($s) { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }
function q($s) { return str_replace(['\\', "'"], ['\\\\', "\\'"], (string)$s); }

$lock = __DIR__ . '/config/installed.lock';
$cfg  = __DIR__ . '/config/config.php';
$sqlf = __DIR__ . '/database.sql';
$done = false; $err = ''; $v = ['host' => 'localhost', 'name' => '', 'user' => '', 'aname' => '', 'aemail' => ''];

if (is_file($lock)) { exit('<p style="font-family:sans-serif;padding:20px">Already installed. Please delete install.php from the server.</p>'); }

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $v = ['host' => trim($_POST['host'] ?? ''), 'name' => trim($_POST['name'] ?? ''), 'user' => trim($_POST['user'] ?? ''),
          'aname' => trim($_POST['aname'] ?? ''), 'aemail' => strtolower(trim($_POST['aemail'] ?? ''))];
    $pass = (string)($_POST['pass'] ?? ''); $apass = (string)($_POST['apass'] ?? '');
    try {
        if ($v['host'] === '' || $v['name'] === '' || $v['user'] === '') throw new Exception('Fill the database host, name and user.');
        if ($v['aname'] === '' || !filter_var($v['aemail'], FILTER_VALIDATE_EMAIL)) throw new Exception('Enter admin name and a valid admin email.');
        if (strlen($apass) < 10) throw new Exception('Admin password must be at least 10 characters.');
        if (!is_file($sqlf)) throw new Exception('database.sql is missing from the backend folder.');
        if (!is_writable(dirname($cfg)) || !is_writable($cfg)) throw new Exception('config/config.php is not writable. Set its permission to 666 or 644 (and folder config 755).');

        try {
            $pdo = new PDO('mysql:host=' . $v['host'] . ';dbname=' . $v['name'] . ';charset=utf8mb4', $v['user'], $pass,
                [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
        } catch (Throwable $e) { throw new Exception('Cannot connect to the database. Check host, name, user and password. (' . $e->getMessage() . ')'); }

        $exists = $pdo->query("SHOW TABLES LIKE 'users'")->fetchColumn();
        if ($exists) throw new Exception('Tables already exist in this database. Use an empty database.');

        // import database.sql (skip comments and the CREATE DATABASE / USE lines)
        $sql = file_get_contents($sqlf);
        $sql = preg_replace('/^\s*--.*$/m', '', $sql);
        foreach (preg_split('/;\s*[\r\n]+/', $sql) as $stmt) {
            $stmt = trim($stmt);
            if ($stmt === '' || preg_match('/^(CREATE\s+DATABASE|USE\s)/i', $stmt)) continue;
            $pdo->exec($stmt);
        }

        $pdo->prepare('INSERT INTO admin_users (name, email, password_hash, role) VALUES (?,?,?,?)')
            ->execute([$v['aname'], $v['aemail'], password_hash($apass, PASSWORD_DEFAULT), 'super_admin']);

        // write config
        $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') || (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https');
        $base = ($https ? 'https' : 'http') . '://' . $_SERVER['HTTP_HOST'] . rtrim(dirname($_SERVER['SCRIPT_NAME']), '/\\') . '/';
        $c = file_get_contents($cfg);
        $set = ['DB_HOST' => $v['host'], 'DB_NAME' => $v['name'], 'DB_USER' => $v['user'], 'DB_PASS' => $pass,
                'BASE_URL' => $base, 'SETUP_KEY' => bin2hex(random_bytes(24))];
        foreach ($set as $k => $val) {
            $c = preg_replace_callback("/define\('" . $k . "',\s*'[^']*'\);/", function ($m) use ($k, $val) { return "define('" . $k . "', '" . q($val) . "');"; }, $c, 1, $n);
            if (!$n) throw new Exception('Could not update ' . $k . ' in config.php');
        }
        if (file_put_contents($cfg, $c) === false) throw new Exception('Could not write config.php');
        file_put_contents($lock, date('c'));
        @unlink($sqlf);
        $done = true; $siteBase = $base;
    } catch (Throwable $e) { $err = $e->getMessage(); }
}
?>
<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Install</title></head>
<body style="font-family:sans-serif;max-width:420px;margin:24px auto;padding:0 16px;background:#0b0b14;color:#eee">
<h2>BATTLE MANIA - Installer</h2>
<?php if ($done): ?>
  <p style="color:#4ade80"><b>Installed successfully.</b></p>
  <p>1. Now <b>delete install.php</b> from the server (File Manager or FTP).</p>
  <p>2. Admin panel: <a style="color:#9d8cff" href="admin/login.php"><?= h($siteBase) ?>admin/login.php</a></p>
  <p>3. Test API: <a style="color:#9d8cff" href="api/app/config.php"><?= h($siteBase) ?>api/app/config.php</a></p>
<?php else: ?>
  <?php if ($err) echo '<p style="background:#3b1414;padding:10px;border-radius:8px">' . h($err) . '</p>'; ?>
  <form method="post">
    <?php
    $f = function ($label, $name, $val = '', $type = 'text') {
        echo '<label style="display:block;margin:12px 0 4px;color:#9a9ab5;font-size:13px">' . h($label) . '</label><input name="' . h($name) . '" type="' . h($type) . '" value="' . h($val) . '" required style="width:100%;padding:10px;border-radius:8px;border:1px solid #333;background:#12121f;color:#fff;box-sizing:border-box">';
    };
    echo '<h3>Database (from your hosting panel)</h3>';
    $f('MySQL hostname (NOT localhost on InfinityFree)', 'host', $v['host']);
    $f('Database name', 'name', $v['name']);
    $f('Database username', 'user', $v['user']);
    $f('Database password', 'pass', '', 'password');
    echo '<h3>Your admin account</h3>';
    $f('Admin name', 'aname', $v['aname']);
    $f('Admin email', 'aemail', $v['aemail'], 'email');
    $f('Admin password (10+ characters)', 'apass', '', 'password');
    ?>
    <button style="margin-top:18px;width:100%;padding:12px;border:0;border-radius:10px;background:#7c5cff;color:#fff;font-weight:700;font-size:16px">Install</button>
  </form>
<?php endif; ?>
</body></html>
