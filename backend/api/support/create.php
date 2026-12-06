<?php
require_once __DIR__ . '/../../bootstrap.php';
require_method('POST');
$u = require_user();
rate_limit('ticket', (string)$u['id'], 5, 3600);
$subject = str_in('subject', 150);
$message = str_in('message', 2000);
$e = [];
if (mb_strlen($subject) < 3)  $e['subject'] = 'Enter a subject';
if (mb_strlen($message) < 10) $e['message'] = 'Describe your problem (at least 10 characters)';
if ($e) json_error('Please correct the highlighted fields', 422, 'validation_error', $e);
$ref = gen_ref('TKT');
db()->prepare('INSERT INTO support_tickets (ticket_ref, user_id, subject, message) VALUES (?,?,?,?)')->execute([$ref, $u['id'], $subject, $message]);
json_ok(['ticket_ref' => $ref, 'status' => 'open'], 'Your request has been submitted');
