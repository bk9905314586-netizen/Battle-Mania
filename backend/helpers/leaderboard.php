<?php
function ist_zone(): DateTimeZone { return new DateTimeZone('Asia/Kolkata'); }

// Period keys in Indian Standard Time. Daily resets at 00:00 IST, monthly on the 1st,
// weekly on the day set in app_settings.weekly_reset_day (1=Monday ... 7=Sunday).
function leaderboard_keys(?DateTimeImmutable $at = null): array {
    $d = ($at ?? new DateTimeImmutable('now', ist_zone()))->setTimezone(ist_zone());
    $resetDay = (int)get_setting('weekly_reset_day', '1');
    if ($resetDay < 1 || $resetDay > 7) $resetDay = 1;
    $diff = ((int)$d->format('N') - $resetDay + 7) % 7;
    return [
        'daily'    => $d->format('Y-m-d'),
        'weekly'   => $d->modify("-$diff days")->format('Y-m-d'),
        'monthly'  => $d->format('Y-m'),
        'all_time' => 'all',
    ];
}

// Called by the admin "approve result" flow, inside the same DB transaction that pays the reward.
function leaderboard_record(PDO $pdo, int $userId, $coins, int $kills, bool $won, ?DateTimeImmutable $at = null): void {
    $st = $pdo->prepare(
        'INSERT INTO leaderboard_stats (user_id, period_type, period_key, winning_coins, total_kills, matches_played, matches_won)
         VALUES (?,?,?,?,?,1,?)
         ON DUPLICATE KEY UPDATE winning_coins = winning_coins + VALUES(winning_coins),
                                 total_kills = total_kills + VALUES(total_kills),
                                 matches_played = matches_played + 1,
                                 matches_won = matches_won + VALUES(matches_won)'
    );
    foreach (leaderboard_keys($at) as $type => $key) {
        $st->execute([$userId, $type, $key, fmt_cents(to_cents($coins)), $kills, $won ? 1 : 0]);
    }
}
