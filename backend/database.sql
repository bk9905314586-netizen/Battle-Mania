-- =====================================================================
-- BATTLE MANIA - Free Fire Tournament App
-- MySQL 8.0+ / MariaDB 10.4+  |  Engine: InnoDB  |  Charset: utf8mb4
-- Import:  mysql -u USER -p < database.sql
-- All times are stored in UTC; leaderboard periods use IST (see notes).
-- =====================================================================

CREATE DATABASE IF NOT EXISTS battle_mania
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE battle_mania;

SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- 1. USERS
-- ---------------------------------------------------------------------
CREATE TABLE users (
  id             BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  player_id      VARCHAR(12)  NOT NULL,
  first_name     VARCHAR(50)  NOT NULL,
  last_name      VARCHAR(50)  NOT NULL,
  username       VARCHAR(30)  NOT NULL,
  mobile         CHAR(10)     NOT NULL,
  email          VARCHAR(150) NOT NULL,
  password_hash  VARCHAR(255) NOT NULL,
  status         ENUM('active','blocked') NOT NULL DEFAULT 'active',
  block_reason   VARCHAR(255) NULL,
  promo_code_used VARCHAR(30) NULL,
  referral_code  VARCHAR(12) NULL,
  referred_by    BIGINT UNSIGNED NULL,
  last_login_at  DATETIME NULL,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_users_player_id (player_id),
  UNIQUE KEY uq_users_username (username),
  UNIQUE KEY uq_users_mobile (mobile),
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_referral (referral_code),
  KEY idx_users_referred_by (referred_by),
  KEY idx_users_status (status),
  KEY idx_users_created (created_at),
  CONSTRAINT chk_users_mobile CHECK (mobile REGEXP '^[6-9][0-9]{9}$')
) ENGINE=InnoDB;

CREATE TABLE user_profiles (
  user_id        BIGINT UNSIGNED PRIMARY KEY,
  avatar_path    VARCHAR(255) NULL,
  free_fire_uid  VARCHAR(20)  NULL,
  free_fire_name VARCHAR(50)  NULL,
  language       ENUM('en','hi') NOT NULL DEFAULT 'en',
  total_matches  INT UNSIGNED NOT NULL DEFAULT 0,
  total_wins     INT UNSIGNED NOT NULL DEFAULT 0,
  total_kills    INT UNSIGNED NOT NULL DEFAULT 0,
  total_winning_coins DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_profiles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- API session tokens (store only the SHA-256 hash of the token)
CREATE TABLE auth_tokens (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id     BIGINT UNSIGNED NOT NULL,
  token_hash  CHAR(64) NOT NULL,
  device_info VARCHAR(255) NULL,
  ip_address  VARCHAR(45) NULL,
  expires_at  DATETIME NOT NULL,
  revoked     TINYINT(1) NOT NULL DEFAULT 0,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_token_hash (token_hash),
  KEY idx_tokens_user (user_id),
  KEY idx_tokens_expiry (expires_at),
  CONSTRAINT fk_tokens_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Firebase Cloud Messaging device tokens
CREATE TABLE user_devices (
  id         BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id    BIGINT UNSIGNED NOT NULL,
  fcm_token  VARCHAR(255) NOT NULL,
  platform   VARCHAR(20) NOT NULL DEFAULT 'android',
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_fcm_token (fcm_token),
  KEY idx_devices_user (user_id),
  CONSTRAINT fk_devices_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Rate limiting (login, register, OTP-like endpoints)
CREATE TABLE rate_limits (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  rate_key    VARCHAR(150) NOT NULL,   -- e.g. "login:1.2.3.4" or "withdraw:user:15"
  hits        INT UNSIGNED NOT NULL DEFAULT 1,
  window_start DATETIME NOT NULL,
  UNIQUE KEY uq_rate_key (rate_key)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. ADMIN
-- ---------------------------------------------------------------------
CREATE TABLE admin_users (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(100) NOT NULL,
  email         VARCHAR(150) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  role          ENUM('super_admin','manager','finance','support') NOT NULL DEFAULT 'manager',
  is_active     TINYINT(1) NOT NULL DEFAULT 1,
  failed_logins TINYINT UNSIGNED NOT NULL DEFAULT 0,
  locked_until  DATETIME NULL,
  last_login_at DATETIME NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_admin_email (email)
) ENGINE=InnoDB;

CREATE TABLE admin_activity_logs (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  admin_id    INT UNSIGNED NULL,
  action      VARCHAR(100) NOT NULL,      -- e.g. "wallet.adjust", "withdrawal.approve"
  entity_type VARCHAR(50)  NULL,
  entity_id   BIGINT UNSIGNED NULL,
  details     JSON NULL,
  ip_address  VARCHAR(45) NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_logs_admin (admin_id),
  KEY idx_logs_entity (entity_type, entity_id),
  KEY idx_logs_created (created_at),
  CONSTRAINT fk_logs_admin FOREIGN KEY (admin_id) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. CONTENT: BANNERS & CATEGORIES
-- ---------------------------------------------------------------------
CREATE TABLE banners (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title        VARCHAR(120) NOT NULL,
  description  VARCHAR(255) NULL,
  image_path   VARCHAR(255) NOT NULL,
  link_url     VARCHAR(500) NULL,
  is_active    TINYINT(1) NOT NULL DEFAULT 1,
  sort_order   INT NOT NULL DEFAULT 0,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_banners_active_order (is_active, sort_order)
) ENGINE=InnoDB;

CREATE TABLE categories (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name         VARCHAR(100) NOT NULL,
  description  VARCHAR(255) NULL,
  image_path   VARCHAR(255) NOT NULL,
  is_active    TINYINT(1) NOT NULL DEFAULT 1,
  sort_order   INT NOT NULL DEFAULT 0,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_categories_active_order (is_active, sort_order)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. TOURNAMENTS & MATCHES
-- ---------------------------------------------------------------------
CREATE TABLE tournaments (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category_id    INT UNSIGNED NOT NULL,
  name           VARCHAR(150) NOT NULL,
  image_path     VARCHAR(255) NULL,
  game_mode      ENUM('solo','duo','squad','clash_squad','lone_wolf','custom') NOT NULL DEFAULT 'solo',
  description    TEXT NULL,
  rules          TEXT NULL,
  total_prize_pool DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  entry_fee      DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  max_players    INT UNSIGNED NOT NULL DEFAULT 48,
  per_kill_reward DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  start_at       DATETIME NOT NULL,
  status         ENUM('draft','upcoming','ongoing','completed','cancelled') NOT NULL DEFAULT 'draft',
  created_by     INT UNSIGNED NULL,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_tournaments_category (category_id, status),
  KEY idx_tournaments_start (start_at),
  CONSTRAINT fk_tournaments_category FOREIGN KEY (category_id) REFERENCES categories(id),
  CONSTRAINT fk_tournaments_admin FOREIGN KEY (created_by) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE matches (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  match_code      VARCHAR(20) NOT NULL,            -- public Match ID shown in app
  tournament_id   INT UNSIGNED NOT NULL,
  name            VARCHAR(150) NOT NULL,
  image_path      VARCHAR(255) NULL,
  room_id         VARCHAR(50)  NULL,
  room_password   VARCHAR(50)  NULL,
  room_release_at DATETIME NULL,                    -- room details hidden until this time
  start_at        DATETIME NOT NULL,
  max_slots       INT UNSIGNED NOT NULL,
  joined_count    INT UNSIGNED NOT NULL DEFAULT 0,  -- maintained inside join transaction
  entry_fee       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  per_kill_reward DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  prize_pool      DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  rules           TEXT NULL,
  live_url        VARCHAR(500) NULL,                -- YouTube / live stream link
  prize_details   TEXT NULL,                        -- winner / reward details written by admin
  status          ENUM('upcoming','ongoing','result_pending','completed','cancelled') NOT NULL DEFAULT 'upcoming',
  results_approved TINYINT(1) NOT NULL DEFAULT 0,   -- guards against double reward payout
  results_approved_at DATETIME NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_matches_code (match_code),
  KEY idx_matches_tournament (tournament_id, status),
  KEY idx_matches_start (start_at),
  CONSTRAINT fk_matches_tournament FOREIGN KEY (tournament_id) REFERENCES tournaments(id) ON DELETE CASCADE,
  CONSTRAINT chk_matches_slots CHECK (joined_count <= max_slots)
) ENGINE=InnoDB;

-- Reward per finishing position (1st, 2nd, 3rd, ... plus special bonuses)
CREATE TABLE match_prizes (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  match_id    BIGINT UNSIGNED NOT NULL,
  position    INT UNSIGNED NOT NULL,
  reward      DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  label       VARCHAR(60) NULL,
  UNIQUE KEY uq_prize_position (match_id, position),
  CONSTRAINT fk_prizes_match FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE tournament_participants (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  match_id        BIGINT UNSIGNED NOT NULL,
  user_id         BIGINT UNSIGNED NOT NULL,
  in_game_name    VARCHAR(50) NOT NULL,
  in_game_uid     VARCHAR(20) NULL,
  slot_number     INT UNSIGNED NULL,
  entry_fee_paid  DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  entry_txn_id    VARCHAR(40) NULL,
  status          ENUM('joined','cancelled','refunded') NOT NULL DEFAULT 'joined',
  joined_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_participant_match_user (match_id, user_id),
  UNIQUE KEY uq_participant_slot (match_id, slot_number),
  KEY idx_participants_user (user_id, joined_at),
  CONSTRAINT fk_participants_match FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE,
  CONSTRAINT fk_participants_user FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE match_results (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  match_id      BIGINT UNSIGNED NOT NULL,
  user_id       BIGINT UNSIGNED NOT NULL,
  position      INT UNSIGNED NULL,
  kills         INT UNSIGNED NOT NULL DEFAULT 0,
  position_reward DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  kill_reward   DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  bonus_reward  DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  total_reward  DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  reward_credited TINYINT(1) NOT NULL DEFAULT 0,
  credited_at   DATETIME NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_result_match_user (match_id, user_id),
  KEY idx_results_user (user_id),
  CONSTRAINT fk_results_match FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE,
  CONSTRAINT fk_results_user FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. WALLET
-- ---------------------------------------------------------------------
CREATE TABLE wallets (
  id               BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id          BIGINT UNSIGNED NOT NULL,
  balance          DECIMAL(14,2) NOT NULL DEFAULT 0.00,          -- total = deposit coins + winning coins
  winning_balance  DECIMAL(14,2) NOT NULL DEFAULT 0.00,          -- part of balance that can be withdrawn
  total_deposited  DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  total_withdrawn  DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  total_winnings   DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_wallet_user (user_id),
  CONSTRAINT fk_wallet_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT chk_wallet_balance CHECK (balance >= 0),   -- balance can never go negative
  CONSTRAINT chk_wallet_winning CHECK (winning_balance >= 0 AND winning_balance <= balance)
) ENGINE=InnoDB;

-- Use SELECT ... FOR UPDATE on the wallets row inside a transaction, then insert here.
CREATE TABLE wallet_transactions (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  txn_id          VARCHAR(40) NOT NULL,
  user_id         BIGINT UNSIGNED NOT NULL,
  type            ENUM('deposit','entry_fee','winning','kill_reward','bonus','promo_bonus',
                       'withdrawal','refund','admin_credit','admin_deduction') NOT NULL,
  direction       ENUM('credit','debit') NOT NULL,
  amount          DECIMAL(14,2) NOT NULL,
  balance_before  DECIMAL(14,2) NOT NULL,
  balance_after   DECIMAL(14,2) NOT NULL,
  status          ENUM('pending','success','failed','reversed') NOT NULL DEFAULT 'success',
  description     VARCHAR(255) NULL,
  reference_type  VARCHAR(30) NULL,     -- 'match','deposit','withdrawal','promo','admin'
  reference_id    BIGINT UNSIGNED NULL,
  reason          VARCHAR(255) NULL,    -- mandatory for admin adjustments
  admin_id        INT UNSIGNED NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_txn_id (txn_id),
  -- one transaction per (type, reference): blocks duplicate entry fees / duplicate payouts
  UNIQUE KEY uq_txn_reference (user_id, type, reference_type, reference_id),
  KEY idx_txn_user_date (user_id, created_at),
  KEY idx_txn_type (user_id, type),
  CONSTRAINT fk_txn_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_txn_admin FOREIGN KEY (admin_id) REFERENCES admin_users(id) ON DELETE SET NULL,
  CONSTRAINT chk_txn_amount CHECK (amount > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. DEPOSITS
-- ---------------------------------------------------------------------
CREATE TABLE payment_methods (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(80) NOT NULL,
  type          ENUM('upi','gateway','manual') NOT NULL DEFAULT 'upi',
  upi_id        VARCHAR(100) NULL,
  qr_image_path VARCHAR(255) NULL,
  instructions  TEXT NULL,
  is_active     TINYINT(1) NOT NULL DEFAULT 1,
  sort_order    INT NOT NULL DEFAULT 0
) ENGINE=InnoDB;

CREATE TABLE deposits (
  id                 BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  deposit_ref        VARCHAR(40) NOT NULL,
  user_id            BIGINT UNSIGNED NOT NULL,
  payment_method_id  INT UNSIGNED NULL,
  amount             DECIMAL(12,2) NOT NULL,
  coins              DECIMAL(12,2) NOT NULL,
  utr_number         VARCHAR(40) NULL,          -- bank reference entered by user
  gateway_order_id   VARCHAR(80) NULL,          -- payment gateway order
  gateway_payment_id VARCHAR(80) NULL,          -- verified server-side by gateway webhook
  status             ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  admin_note         VARCHAR(255) NULL,
  verified_by        INT UNSIGNED NULL,
  verified_at        DATETIME NULL,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_deposit_ref (deposit_ref),
  UNIQUE KEY uq_deposit_utr (utr_number),                -- same UTR can't be used twice
  UNIQUE KEY uq_deposit_gateway_payment (gateway_payment_id),
  KEY idx_deposits_user (user_id, created_at),
  KEY idx_deposits_status (status, created_at),
  CONSTRAINT fk_deposits_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_deposits_method FOREIGN KEY (payment_method_id) REFERENCES payment_methods(id) ON DELETE SET NULL,
  CONSTRAINT fk_deposits_admin FOREIGN KEY (verified_by) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. WITHDRAWALS & REDEEM CODES
-- ---------------------------------------------------------------------
CREATE TABLE withdrawals (
  id               BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  request_id       VARCHAR(40) NOT NULL,
  user_id          BIGINT UNSIGNED NOT NULL,
  method           ENUM('bank','upi','google_play') NOT NULL,
  amount           DECIMAL(12,2) NOT NULL,       -- coins deducted from wallet
  charge           DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  net_amount       DECIMAL(12,2) NOT NULL,       -- amount - charge
  account_holder   VARCHAR(100) NULL,
  account_number   VARCHAR(30) NULL,
  ifsc_code        VARCHAR(15) NULL,
  bank_name        VARCHAR(100) NULL,
  upi_id           VARCHAR(100) NULL,
  status           ENUM('pending','processing','approved','rejected','completed') NOT NULL DEFAULT 'pending',
  admin_note       VARCHAR(255) NULL,
  payout_reference VARCHAR(80) NULL,
  processed_by     INT UNSIGNED NULL,
  processed_at     DATETIME NULL,
  refunded         TINYINT(1) NOT NULL DEFAULT 0,   -- guards against double refund
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_withdraw_request (request_id),
  KEY idx_withdraw_user (user_id, created_at),
  KEY idx_withdraw_status (status, created_at),
  CONSTRAINT fk_withdraw_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_withdraw_admin FOREIGN KEY (processed_by) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE redeem_codes (
  id                 BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code               VARCHAR(100) NOT NULL,
  face_value         DECIMAL(10,2) NULL,
  status             ENUM('available','assigned','redeemed','void') NOT NULL DEFAULT 'available',
  assigned_withdrawal_id BIGINT UNSIGNED NULL,
  assigned_user_id   BIGINT UNSIGNED NULL,
  assigned_by        INT UNSIGNED NULL,
  assigned_at        DATETIME NULL,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_redeem_code (code),
  UNIQUE KEY uq_redeem_withdrawal (assigned_withdrawal_id),   -- one code per withdrawal
  KEY idx_redeem_user (assigned_user_id),
  KEY idx_redeem_status (status),
  CONSTRAINT fk_redeem_withdrawal FOREIGN KEY (assigned_withdrawal_id) REFERENCES withdrawals(id) ON DELETE SET NULL,
  CONSTRAINT fk_redeem_user FOREIGN KEY (assigned_user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_redeem_admin FOREIGN KEY (assigned_by) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 8. LEADERBOARD
-- period_key examples (computed in IST by the backend):
--   daily   -> '2026-12-05'
--   weekly  -> '2026-W49' (week start day is configurable in app_settings)
--   monthly -> '2026-12'
--   all_time-> 'all'
-- Updated inside the same transaction that credits match rewards.
-- ---------------------------------------------------------------------
CREATE TABLE leaderboard_stats (
  id             BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id        BIGINT UNSIGNED NOT NULL,
  period_type    ENUM('daily','weekly','monthly','all_time') NOT NULL,
  period_key     VARCHAR(12) NOT NULL,
  winning_coins  DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  total_kills    INT UNSIGNED NOT NULL DEFAULT 0,
  matches_played INT UNSIGNED NOT NULL DEFAULT 0,
  matches_won    INT UNSIGNED NOT NULL DEFAULT 0,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_lb_user_period (user_id, period_type, period_key),
  KEY idx_lb_coins (period_type, period_key, winning_coins),
  KEY idx_lb_kills (period_type, period_key, total_kills),
  CONSTRAINT fk_lb_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 8b. REFERRALS
-- ---------------------------------------------------------------------
CREATE TABLE referrals (
  id               BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  referrer_id      BIGINT UNSIGNED NOT NULL,
  referred_id      BIGINT UNSIGNED NOT NULL,
  reward_referrer  DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  reward_referred  DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_referred (referred_id),
  KEY idx_referrer (referrer_id, created_at),
  CONSTRAINT fk_ref_referrer FOREIGN KEY (referrer_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_ref_referred FOREIGN KEY (referred_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 9. PROMO CODES
-- ---------------------------------------------------------------------
CREATE TABLE promo_codes (
  id               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code             VARCHAR(30) NOT NULL,
  bonus_coins      DECIMAL(10,2) NOT NULL,
  expires_at       DATETIME NULL,
  global_limit     INT UNSIGNED NULL,           -- NULL = unlimited total uses
  per_user_limit   INT UNSIGNED NOT NULL DEFAULT 1,
  used_count       INT UNSIGNED NOT NULL DEFAULT 0,
  is_active        TINYINT(1) NOT NULL DEFAULT 1,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_promo_code (code)
) ENGINE=InnoDB;

CREATE TABLE promo_code_usage (
  id           BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  promo_id     INT UNSIGNED NOT NULL,
  user_id      BIGINT UNSIGNED NOT NULL,
  bonus_coins  DECIMAL(10,2) NOT NULL,
  used_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_promo_usage (promo_id, user_id),
  CONSTRAINT fk_promo_usage_promo FOREIGN KEY (promo_id) REFERENCES promo_codes(id) ON DELETE CASCADE,
  CONSTRAINT fk_promo_usage_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 10. NOTIFICATIONS
-- ---------------------------------------------------------------------
CREATE TABLE notifications (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title         VARCHAR(150) NOT NULL,
  message       TEXT NOT NULL,
  type          ENUM('tournament','match_reminder','match_result','winning','deposit',
                     'withdrawal','general') NOT NULL DEFAULT 'general',
  target        ENUM('all','selected','tournament') NOT NULL DEFAULT 'all',
  tournament_id INT UNSIGNED NULL,
  match_id      BIGINT UNSIGNED NULL,
  push_sent     TINYINT(1) NOT NULL DEFAULT 0,
  created_by    INT UNSIGNED NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_notif_created (created_at),
  CONSTRAINT fk_notif_tournament FOREIGN KEY (tournament_id) REFERENCES tournaments(id) ON DELETE SET NULL,
  CONSTRAINT fk_notif_match FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE SET NULL,
  CONSTRAINT fk_notif_admin FOREIGN KEY (created_by) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Per-user inbox. Broadcast ("all") notifications are fanned out into this table.
CREATE TABLE user_notifications (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  notification_id BIGINT UNSIGNED NOT NULL,
  user_id         BIGINT UNSIGNED NOT NULL,
  is_read         TINYINT(1) NOT NULL DEFAULT 0,
  read_at         DATETIME NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_user_notification (notification_id, user_id),
  KEY idx_un_user (user_id, is_read, created_at),
  CONSTRAINT fk_un_notification FOREIGN KEY (notification_id) REFERENCES notifications(id) ON DELETE CASCADE,
  CONSTRAINT fk_un_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 11. SETTINGS & SUPPORT
-- ---------------------------------------------------------------------
CREATE TABLE app_settings (
  setting_key   VARCHAR(60) PRIMARY KEY,
  setting_value TEXT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE support_tickets (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  ticket_ref  VARCHAR(20) NOT NULL,
  user_id     BIGINT UNSIGNED NOT NULL,
  subject     VARCHAR(150) NOT NULL,
  message     TEXT NOT NULL,
  status      ENUM('open','in_progress','resolved','closed') NOT NULL DEFAULT 'open',
  admin_reply TEXT NULL,
  replied_by  INT UNSIGNED NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_ticket_ref (ticket_ref),
  KEY idx_tickets_user (user_id, created_at),
  KEY idx_tickets_status (status),
  CONSTRAINT fk_tickets_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_tickets_admin FOREIGN KEY (replied_by) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- DEFAULT SETTINGS (editable from the admin panel)
-- ---------------------------------------------------------------------
INSERT INTO app_settings (setting_key, setting_value) VALUES
  ('app_name',               'BATTLE MANIA'),
  ('app_logo',               ''),
  ('splash_image',           ''),
  ('support_email',          ''),
  ('support_phone',          ''),
  ('upi_id',                 ''),
  ('min_deposit',            '10'),
  ('max_deposit',            '10000'),
  ('min_withdrawal',         '50'),
  ('max_withdrawal',         '5000'),
  ('withdrawal_charge_type', 'percent'),   -- 'percent' or 'flat'
  ('withdrawal_charge',      '0'),
  ('withdraw_bank_enabled',  '1'),
  ('withdraw_upi_enabled',   '1'),
  ('withdraw_gplay_enabled', '1'),
  ('coin_to_rupee_rate',     '1'),
  ('weekly_reset_day',       '1'),         -- 1 = Monday ... 7 = Sunday (IST)
  ('maintenance_mode',       '0'),
  ('signup_bonus',           '0'),
  ('referral_enabled',       '1'),
  ('referral_bonus_referrer','10'),
  ('referral_bonus_new',     '5'),
  ('redeem_instructions',    'Open Google Play Store > Profile > Payments & subscriptions > Redeem code, then enter the code.'),
  ('terms_conditions',       ''),
  ('privacy_policy',         ''),
  ('about_us',               '');

-- ---------------------------------------------------------------------
-- NOTES
-- * No admin account is inserted here on purpose (never ship a default
--   password). The backend will include setup/create_admin.php that
--   creates the first super_admin with password_hash().
-- * Wallet rule (implemented in PHP): BEGIN; SELECT ... FROM wallets
--   WHERE user_id=? FOR UPDATE; update balance; INSERT wallet_transactions;
--   COMMIT. The uq_txn_reference key makes duplicate entry-fee charges
--   and duplicate reward credits impossible even under race conditions.
-- ---------------------------------------------------------------------
