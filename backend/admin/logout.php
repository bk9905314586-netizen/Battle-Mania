<?php
require_once __DIR__ . '/inc/init.php';
if (admin() && $_SERVER['REQUEST_METHOD'] === 'POST') { csrf_check(); admin_log('admin.logout'); }
$_SESSION = [];
session_destroy();
redirect('login.php');
