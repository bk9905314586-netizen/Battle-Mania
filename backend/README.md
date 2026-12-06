# BATTLE MANIA Backend – Part 1 (User side)

## Setup
1. Import `database.sql` in phpMyAdmin.
2. Upload this `backend` folder to your hosting (e.g. public_html/backend).
3. Edit `config/config.php`: DB_NAME, DB_USER, DB_PASS, BASE_URL, SETUP_KEY.
4. Make sure `uploads/` is writable (permission 755 or 775).
5. Open `https://yourdomain.com/backend/setup/create_admin.php?key=YOUR_SETUP_KEY`, create the admin, then DELETE the `setup` folder.
6. Use HTTPS only. Requires PHP 8.0+ with PDO MySQL and fileinfo.

## Response format
Success: {"success":true,"message":"...","data":{...}}
Error:   {"success":false,"message":"...","code":"...","errors":{field:msg}}
Protected APIs need header:  Authorization: Bearer <token>

## Endpoints
| Method | URL | Auth | Body / Query |
|---|---|---|---|
| POST | api/auth/register.php | no | first_name, last_name, username, mobile, email, password, confirm_password, promo_code (optional) |
| POST | api/auth/login.php | no | identifier (mobile/email/username), password |
| POST | api/auth/logout.php | yes | – |
| GET  | api/profile/get.php | yes | – |
| POST | api/profile/update.php | yes | first_name, last_name, free_fire_uid, free_fire_name, language (en/hi) |
| POST | api/profile/change_password.php | yes | current_password, new_password, confirm_password |
| POST | api/profile/upload_avatar.php | yes | multipart field `avatar` (jpg/png/webp, max 2MB) |
| GET  | api/wallet/summary.php | yes | – |
| GET  | api/wallet/transactions.php | yes | filter=all/deposit/withdrawal/winning/entry_fee/refund, page, limit |

## Error codes
validation_error, duplicate, invalid_credentials, unauthorized, account_blocked, rate_limited, maintenance, server_error

## Part 2 endpoints (all need Authorization header)
| Method | URL | Body / Query |
|---|---|---|
| GET | api/tournaments/list.php | category_id, status=upcoming/ongoing/completed, page, limit |
| GET | api/tournaments/details.php | id (returns tournament + its matches) |
| GET | api/matches/details.php | id (rules, prizes, players, room ID/password after release if joined) |
| POST | api/matches/join.php | match_id, in_game_name (entry fee deducted automatically) |
| GET | api/contests/my.php | tab=upcoming/ongoing/completed, page |
| GET | api/deposits/info.php | – (methods, UPI, QR, limits) |
| POST | api/deposits/create.php | amount, payment_method_id, utr_number (status pending until verified) |
| GET | api/deposits/history.php | page |
| GET | api/withdrawals/info.php | – |
| POST | api/withdrawals/create.php | method=bank/upi/google_play, amount, + bank: account_holder, account_number, ifsc_code, bank_name / upi: upi_id |
| GET | api/withdrawals/history.php | page (redeem code shown only to its owner after admin assigns it) |

Extra error codes: insufficient_balance, already_joined, match_full, match_closed, too_many_pending, not_found
Settings: `coin_to_rupee_rate` = coins given per Rs 1 deposited.

## Part 3 endpoints
Public (no login): GET api/app/config.php, GET api/app/pages.php?type=terms|privacy|about, GET api/banners/list.php, GET api/categories/list.php
With login (Authorization header):
| Method | URL | Body / Query |
|---|---|---|
| GET | api/leaderboard/list.php | period=daily/weekly/monthly/all_time, sort=coins/kills (top 100 + your own rank in `me`) |
| GET | api/notifications/list.php | page |
| POST | api/notifications/read.php | id  OR  all=true |
| POST | api/notifications/register_device.php | fcm_token |
| POST | api/notifications/unregister_device.php | fcm_token |
| POST | api/promo/apply.php | code |
| POST | api/support/create.php | subject, message |
| GET | api/support/list.php | page |
| GET | api/profile/stats.php | – |

Leaderboard resets use Indian Standard Time. Weekly start day = app_settings.weekly_reset_day (1=Mon..7=Sun).
Push notifications (optional): add `define('FCM_SERVICE_ACCOUNT_FILE', '/path/outside/public_html/firebase.json');` to config.php.

## Part 4 - Admin panel
Open: https://yourdomain.com/backend/admin/login.php  (login with the admin you created in setup/create_admin.php)
Needs Part 3 files (helpers/leaderboard.php, helpers/notify.php) to be uploaded too.
Roles: super_admin (all), manager (tournaments, categories, banners, promo, notifications, support, block users),
finance (deposits, withdrawals, redeem codes, payment methods, wallet adjustments), support (users view, tickets).
Typical first-time flow: Settings -> Payment Methods -> Categories -> Tournaments -> Matches (room, prizes) -> after the match, enter results -> "Approve results & pay rewards".
All times in the panel are Indian Standard Time (IST); the database stores UTC.
