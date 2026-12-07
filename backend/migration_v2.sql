-- Only needed if you ALREADY installed the older database. New installs via install.php do not need this.
ALTER TABLE wallets ADD COLUMN winning_balance DECIMAL(14,2) NOT NULL DEFAULT 0.00 AFTER balance;
ALTER TABLE matches ADD COLUMN live_url VARCHAR(500) NULL, ADD COLUMN prize_details TEXT NULL;
ALTER TABLE users ADD COLUMN referral_code VARCHAR(12) NULL, ADD COLUMN referred_by BIGINT UNSIGNED NULL;
UPDATE users SET referral_code = UPPER(SUBSTRING(MD5(CONCAT(id, RAND())), 1, 8)) WHERE referral_code IS NULL;
ALTER TABLE users ADD UNIQUE KEY uq_users_referral (referral_code), ADD KEY idx_users_referred_by (referred_by);
CREATE TABLE referrals (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  referrer_id BIGINT UNSIGNED NOT NULL, referred_id BIGINT UNSIGNED NOT NULL,
  reward_referrer DECIMAL(10,2) NOT NULL DEFAULT 0.00, reward_referred DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_referred (referred_id), KEY idx_referrer (referrer_id, created_at),
  FOREIGN KEY (referrer_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (referred_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;
INSERT IGNORE INTO app_settings (setting_key, setting_value) VALUES ('referral_enabled','1'),('referral_bonus_referrer','10'),('referral_bonus_new','5');
