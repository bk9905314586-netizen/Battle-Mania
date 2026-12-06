<?php
function json_out(array $payload, int $status = 200): void {
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('X-Content-Type-Options: nosniff');
    header('Cache-Control: no-store');
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}
function json_ok($data = [], string $message = 'OK'): void {
    json_out(['success' => true, 'message' => $message, 'data' => $data], 200);
}
// $code is a stable machine-readable code the Flutter app can translate (English/Hindi)
function json_error(string $message, int $status = 400, string $code = 'error', $errors = null): void {
    $out = ['success' => false, 'message' => $message, 'code' => $code];
    if ($errors !== null) $out['errors'] = $errors;
    json_out($out, $status);
}
function require_method(string $m): void {
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== $m) json_error('Method not allowed', 405, 'method_not_allowed');
}
function input(): array {
    static $d = null;
    if ($d !== null) return $d;
    $j = json_decode(file_get_contents('php://input') ?: '', true);
    return $d = (is_array($j) ? $j : $_POST);
}
function str_in(string $key, int $max = 255): string {
    $v = input()[$key] ?? '';
    return is_string($v) ? trim(mb_substr($v, 0, $max)) : '';
}
// passwords must NOT be trimmed
function raw_in(string $key, int $max = 200): string {
    $v = input()[$key] ?? '';
    return is_string($v) ? mb_substr($v, 0, $max) : '';
}
function iso_date(?string $utc): ?string {
    return $utc ? gmdate('c', strtotime($utc . ' UTC')) : null;
}
set_exception_handler(function (Throwable $e) {
    error_log('Unhandled: ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
    json_error(APP_DEBUG ? $e->getMessage() : 'Something went wrong. Please try again.', 500, 'server_error');
});

function page_params(int $maxLimit = 50): array {
    $page  = max(1, (int)($_GET['page'] ?? 1));
    $limit = min($maxLimit, max(1, (int)($_GET['limit'] ?? 20)));
    return [$page, $limit, ($page - 1) * $limit];
}
