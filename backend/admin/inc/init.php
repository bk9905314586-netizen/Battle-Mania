<?php
require_once __DIR__ . '/../../bootstrap.php';

set_exception_handler(function (Throwable $e) {
    error_log('Admin error: ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
    http_response_code(500);
    echo '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><body style="font-family:sans-serif;padding:24px;background:#0b0b14;color:#eee"><h3>Something went wrong</h3><p>' .
         (APP_DEBUG ? htmlspecialchars($e->getMessage()) : 'Please go back and try again.') . '</p><p><a style="color:#8b7bff" href="index.php">Dashboard</a></p>';
    exit;
});

header('X-Frame-Options: DENY');
header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: same-origin');
header("Content-Security-Policy: default-src 'self'; img-src 'self' data: https:; style-src 'self' 'unsafe-inline'; script-src 'self'; form-action 'self'; frame-ancestors 'none'");
header('Cache-Control: no-store');

$__secure = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') || (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https');
session_name('bm_admin');
session_set_cookie_params(['lifetime' => 0, 'path' => '/', 'secure' => $__secure, 'httponly' => true, 'samesite' => 'Lax']);
session_start();

require_once __DIR__ . '/ops.php';

/* ---------- basics ---------- */
function h($s): string { return htmlspecialchars((string)$s, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8'); }
function csrf_token(): string { if (empty($_SESSION['csrf'])) $_SESSION['csrf'] = bin2hex(random_bytes(32)); return $_SESSION['csrf']; }
function csrf_field(): string { return '<input type="hidden" name="csrf" value="' . h(csrf_token()) . '">'; }
function csrf_check(): void {
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
        $t = $_POST['csrf'] ?? '';
        if (!is_string($t) || !hash_equals(csrf_token(), $t)) { http_response_code(419); exit('Session expired. Go back, refresh the page and try again.'); }
    }
}
function flash(string $msg, string $type = 'ok'): void { $_SESSION['flash'][] = [$type, $msg]; }
function redirect(string $url): void { header('Location: ' . $url); exit; }
function admin(): ?array { return $_SESSION['admin'] ?? null; }
function has_role(array $roles): bool { $a = admin(); return $a && ($a['role'] === 'super_admin' || in_array($a['role'], $roles, true)); }

function require_admin(array $roles = []): array {
    $a = admin();
    if (!$a) redirect('login.php');
    if (time() - ($_SESSION['last'] ?? 0) > 7200) { session_destroy(); redirect('login.php'); }
    $_SESSION['last'] = time();
    $st = db()->prepare('SELECT id, name, role, is_active FROM admin_users WHERE id = ?');
    $st->execute([$a['id']]);
    $r = $st->fetch();
    if (!$r || !(int)$r['is_active']) { session_destroy(); redirect('login.php'); }
    $_SESSION['admin'] = ['id' => (int)$r['id'], 'name' => $r['name'], 'role' => $r['role']];
    if ($roles && !has_role($roles)) { http_response_code(403); exit('You do not have permission to open this page.'); }
    csrf_check();
    return $_SESSION['admin'];
}

function admin_log(string $action, ?string $entityType = null, ?int $entityId = null, array $details = []): void {
    $id = $_SESSION['admin']['id'] ?? null;
    db()->prepare('INSERT INTO admin_activity_logs (admin_id, action, entity_type, entity_id, details, ip_address) VALUES (?,?,?,?,?,?)')
        ->execute([$id, $action, $entityType, $entityId, $details ? json_encode($details, JSON_UNESCAPED_UNICODE) : null, client_ip()]);
}

function scalar(string $sql, array $args = []) { $s = db()->prepare($sql); $s->execute($args); return $s->fetchColumn(); }
function rows(string $sql, array $args = []): array { $s = db()->prepare($sql); $s->execute($args); return $s->fetchAll(); }
function row(string $sql, array $args = []) { $s = db()->prepare($sql); $s->execute($args); return $s->fetch(); }

/* ---------- formatting ---------- */
function money($v): string { return number_format((float)$v, 2); }
function ist_fmt(?string $utc, string $f = 'd M Y, h:i A'): string {
    if (!$utc) return '-';
    return (new DateTimeImmutable($utc, new DateTimeZone('UTC')))->setTimezone(ist_zone())->format($f);
}
function ist_input_to_utc(string $s): ?string {
    $s = trim($s);
    if ($s === '') return null;
    try { return (new DateTimeImmutable($s, ist_zone()))->setTimezone(new DateTimeZone('UTC'))->format('Y-m-d H:i:s'); }
    catch (Throwable $e) { return null; }
}
function utc_to_ist_input(?string $utc): string { return $utc ? ist_fmt($utc, 'Y-m-d\TH:i') : ''; }

function badge(string $s): string {
    $c = ['pending' => 'warn', 'processing' => 'info', 'approved' => 'ok', 'completed' => 'ok', 'rejected' => 'bad', 'active' => 'ok',
          'blocked' => 'bad', 'upcoming' => 'info', 'ongoing' => 'warn', 'cancelled' => 'bad', 'result_pending' => 'warn', 'open' => 'warn',
          'resolved' => 'ok', 'closed' => 'muted', 'in_progress' => 'info', 'draft' => 'muted', 'available' => 'ok', 'assigned' => 'info',
          'redeemed' => 'ok', 'void' => 'bad', 'success' => 'ok', 'failed' => 'bad', 'refunded' => 'info', 'joined' => 'ok'];
    return '<span class="badge ' . ($c[$s] ?? 'muted') . '">' . h(str_replace('_', ' ', $s)) . '</span>';
}

function pager(int $total, int $per, int $page): string {
    $pages = (int)ceil($total / $per);
    if ($pages <= 1) return '';
    $out = '<div class="pager">';
    for ($p = max(1, $page - 3); $p <= min($pages, $page + 3); $p++) {
        $q = http_build_query(array_merge($_GET, ['page' => $p]));
        $out .= '<a class="' . ($p === $page ? 'cur' : '') . '" href="?' . h($q) . '">' . $p . '</a>';
    }
    return $out . '</div>';
}
function cur_page(): int { return max(1, (int)($_GET['page'] ?? 1)); }

/* ---------- form helpers (labels/options are trusted literals or escaped here) ---------- */
function f_input(string $label, string $name, $val = '', string $type = 'text', string $extra = ''): string {
    return '<label>' . h($label) . '<input type="' . h($type) . '" name="' . h($name) . '" value="' . h($val) . '" ' . $extra . '></label>';
}
function f_select(string $label, string $name, array $opts, $sel, string $extra = ''): string {
    $o = '';
    foreach ($opts as $v => $t) $o .= '<option value="' . h($v) . '"' . ((string)$v === (string)$sel ? ' selected' : '') . '>' . h($t) . '</option>';
    return '<label>' . h($label) . '<select name="' . h($name) . '" ' . $extra . '>' . $o . '</select></label>';
}
function f_text(string $label, string $name, $val = '', int $rows = 4, string $extra = ''): string {
    return '<label>' . h($label) . '<textarea name="' . h($name) . '" rows="' . $rows . '" ' . $extra . '>' . h($val) . '</textarea></label>';
}
function post_str(string $k, int $max = 255): string { $v = $_POST[$k] ?? ''; return is_string($v) ? trim(mb_substr($v, 0, $max)) : ''; }
function post_num(string $k): float { return round((float)($_POST[$k] ?? 0), 2); }
function post_int(string $k): int { return (int)($_POST[$k] ?? 0); }

function admin_upload(string $field, string $subdir, ?string &$err = null): ?string {
    if (empty($_FILES[$field]['name'])) return null;
    $f = $_FILES[$field];
    if ($f['error'] !== UPLOAD_ERR_OK) { $err = 'Image upload failed'; return null; }
    if ($f['size'] > 5 * 1048576) { $err = 'Image is too large (max 5 MB)'; return null; }
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($f['tmp_name']);
    if (!in_array($mime, ['image/jpeg', 'image/png', 'image/webp'], true) || @getimagesize($f['tmp_name']) === false) { $err = 'Only JPG, PNG or WEBP images are allowed'; return null; }
    return save_image_upload($f, $subdir, 5 * 1048576);
}

/* ---------- layout ---------- */
function page_head(string $title): void {
    $a = admin();
    $nav = [
        ['Dashboard', 'index.php', []],
        ['Users', 'users.php', ['manager', 'finance', 'support']],
        ['Tournaments', 'tournaments.php', ['manager']],
        ['Categories', 'categories.php', ['manager']],
        ['Banners', 'banners.php', ['manager']],
        ['Deposits', 'deposits.php', ['finance']],
        ['Withdrawals', 'withdrawals.php', ['finance']],
        ['Redeem Codes', 'redeem_codes.php', ['finance']],
        ['Leaderboard', 'leaderboard.php', ['manager', 'finance', 'support']],
        ['Promo Codes', 'promos.php', ['manager']],
        ['Notifications', 'notifications.php', ['manager']],
        ['Support', 'support.php', ['manager', 'support']],
        ['Payment Methods', 'payment_methods.php', ['finance']],
        ['Settings', 'settings.php', ['super_admin']],
        ['Admins', 'admin_users.php', ['super_admin']],
    ];
    $cur = basename($_SERVER['SCRIPT_NAME']);
    echo '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">';
    echo '<title>' . h($title) . ' - ' . h(get_setting('app_name', 'BATTLE MANIA')) . '</title><link rel="stylesheet" href="assets/style.css"></head><body>';
    echo '<header class="top"><button class="burger" id="burger" type="button">&#9776;</button><b>' . h(get_setting('app_name', 'BATTLE MANIA')) . ' Admin</b>';
    echo '<span class="who">' . h($a['name']) . ' (' . h($a['role']) . ')</span>';
    echo '<form method="post" action="logout.php">' . csrf_field() . '<button class="btn sm ghost">Logout</button></form></header>';
    echo '<div class="wrap"><nav id="nav">';
    foreach ($nav as [$l, $f, $r]) if (!$r || has_role($r)) echo '<a class="' . ($cur === $f ? 'on' : '') . '" href="' . $f . '">' . h($l) . '</a>';
    echo '</nav><main><h1>' . h($title) . '</h1>';
    foreach ($_SESSION['flash'] ?? [] as [$t, $m]) echo '<div class="flash ' . h($t) . '">' . h($m) . '</div>';
    unset($_SESSION['flash']);
}
function page_foot(): void { echo '</main></div><script src="assets/app.js"></script></body></html>'; }
