-- ============================================================
-- Step 0094 - carry the old daily stats into the ranked store
-- ============================================================
-- Adds up every player's rows in player_stats_daily and writes the totals
-- to ranked_values (namespace 'stats') for all time, for each year and for
-- each month. It inserts and updates rows in ranked_values only.
--
-- The realm of each old row is the gear group of the server that wrote it
-- (hive_servers.gear_group); a server that is no longer listed counts as
-- ALPHA.
--
-- Old name -> new name:
--   kills -> kills                  deaths -> deaths
--   playtime_seconds -> playtime_s  distance_traveled -> distance_m
--   money_earned -> money_earned    money_spent -> money_spent
--   longest_life_sec -> longest_life_s (the largest value, not a sum)
--   hvt_kills -> hvt_kills          missions_completed -> missions
--
-- Running it again writes the same numbers again.
-- ============================================================

-- All time.
INSERT INTO ranked_values
    (hive_id, share_group, namespace, owner_uid, name, detail, period, value)
SELECT x.hive_id, x.share_group, 'stats', x.player_uid, x.name, '', 'ALL', x.v
FROM (
    SELECT t.hive_id, t.share_group, t.player_uid, n.name,
           CASE n.name
               WHEN 'kills'          THEN t.kills
               WHEN 'deaths'         THEN t.deaths
               WHEN 'playtime_s'     THEN t.playtime_s
               WHEN 'money_earned'   THEN t.money_earned
               WHEN 'money_spent'    THEN t.money_spent
               WHEN 'distance_m'     THEN t.distance_m
               WHEN 'longest_life_s' THEN t.longest_life_s
               WHEN 'hvt_kills'      THEN t.hvt_kills
               WHEN 'missions'       THEN t.missions
           END AS v
    FROM (
        SELECT d.hive_id,
               COALESCE(NULLIF(hs.gear_group, ''), 'ALPHA') AS share_group,
               d.player_uid,
               SUM(d.kills)                    AS kills,
               SUM(d.deaths)                   AS deaths,
               SUM(d.playtime_seconds)         AS playtime_s,
               SUM(d.money_earned)             AS money_earned,
               SUM(d.money_spent)              AS money_spent,
               ROUND(SUM(d.distance_traveled)) AS distance_m,
               MAX(d.longest_life_sec)         AS longest_life_s,
               SUM(d.hvt_kills)                AS hvt_kills,
               SUM(d.missions_completed)       AS missions
        FROM player_stats_daily d
        LEFT JOIN hive_servers hs
               ON hs.hive_id   = d.hive_id
              AND hs.server_id = d.server_id
        GROUP BY d.hive_id, COALESCE(NULLIF(hs.gear_group, ''), 'ALPHA'), d.player_uid
    ) t
    CROSS JOIN (
        SELECT 'kills' AS name UNION ALL SELECT 'deaths' UNION ALL SELECT 'playtime_s'
        UNION ALL SELECT 'money_earned' UNION ALL SELECT 'money_spent'
        UNION ALL SELECT 'distance_m' UNION ALL SELECT 'longest_life_s'
        UNION ALL SELECT 'hvt_kills' UNION ALL SELECT 'missions'
    ) n
) x
WHERE x.v > 0
ON DUPLICATE KEY UPDATE value = VALUES(value);

-- Each year.
INSERT INTO ranked_values
    (hive_id, share_group, namespace, owner_uid, name, detail, period, value)
SELECT x.hive_id, x.share_group, 'stats', x.player_uid, x.name, '', x.period, x.v
FROM (
    SELECT t.hive_id, t.share_group, t.player_uid, t.period, n.name,
           CASE n.name
               WHEN 'kills'          THEN t.kills
               WHEN 'deaths'         THEN t.deaths
               WHEN 'playtime_s'     THEN t.playtime_s
               WHEN 'money_earned'   THEN t.money_earned
               WHEN 'money_spent'    THEN t.money_spent
               WHEN 'distance_m'     THEN t.distance_m
               WHEN 'longest_life_s' THEN t.longest_life_s
               WHEN 'hvt_kills'      THEN t.hvt_kills
               WHEN 'missions'       THEN t.missions
           END AS v
    FROM (
        SELECT d.hive_id,
               COALESCE(NULLIF(hs.gear_group, ''), 'ALPHA') AS share_group,
               d.player_uid,
               CONCAT('Y', DATE_FORMAT(d.stat_date, '%Y')) AS period,
               SUM(d.kills)                    AS kills,
               SUM(d.deaths)                   AS deaths,
               SUM(d.playtime_seconds)         AS playtime_s,
               SUM(d.money_earned)             AS money_earned,
               SUM(d.money_spent)              AS money_spent,
               ROUND(SUM(d.distance_traveled)) AS distance_m,
               MAX(d.longest_life_sec)         AS longest_life_s,
               SUM(d.hvt_kills)                AS hvt_kills,
               SUM(d.missions_completed)       AS missions
        FROM player_stats_daily d
        LEFT JOIN hive_servers hs
               ON hs.hive_id   = d.hive_id
              AND hs.server_id = d.server_id
        GROUP BY d.hive_id, COALESCE(NULLIF(hs.gear_group, ''), 'ALPHA'), d.player_uid,
                 CONCAT('Y', DATE_FORMAT(d.stat_date, '%Y'))
    ) t
    CROSS JOIN (
        SELECT 'kills' AS name UNION ALL SELECT 'deaths' UNION ALL SELECT 'playtime_s'
        UNION ALL SELECT 'money_earned' UNION ALL SELECT 'money_spent'
        UNION ALL SELECT 'distance_m' UNION ALL SELECT 'longest_life_s'
        UNION ALL SELECT 'hvt_kills' UNION ALL SELECT 'missions'
    ) n
) x
WHERE x.v > 0
ON DUPLICATE KEY UPDATE value = VALUES(value);

-- Each month.
INSERT INTO ranked_values
    (hive_id, share_group, namespace, owner_uid, name, detail, period, value)
SELECT x.hive_id, x.share_group, 'stats', x.player_uid, x.name, '', x.period, x.v
FROM (
    SELECT t.hive_id, t.share_group, t.player_uid, t.period, n.name,
           CASE n.name
               WHEN 'kills'          THEN t.kills
               WHEN 'deaths'         THEN t.deaths
               WHEN 'playtime_s'     THEN t.playtime_s
               WHEN 'money_earned'   THEN t.money_earned
               WHEN 'money_spent'    THEN t.money_spent
               WHEN 'distance_m'     THEN t.distance_m
               WHEN 'longest_life_s' THEN t.longest_life_s
               WHEN 'hvt_kills'      THEN t.hvt_kills
               WHEN 'missions'       THEN t.missions
           END AS v
    FROM (
        SELECT d.hive_id,
               COALESCE(NULLIF(hs.gear_group, ''), 'ALPHA') AS share_group,
               d.player_uid,
               CONCAT('M', DATE_FORMAT(d.stat_date, '%Y%m')) AS period,
               SUM(d.kills)                    AS kills,
               SUM(d.deaths)                   AS deaths,
               SUM(d.playtime_seconds)         AS playtime_s,
               SUM(d.money_earned)             AS money_earned,
               SUM(d.money_spent)              AS money_spent,
               ROUND(SUM(d.distance_traveled)) AS distance_m,
               MAX(d.longest_life_sec)         AS longest_life_s,
               SUM(d.hvt_kills)                AS hvt_kills,
               SUM(d.missions_completed)       AS missions
        FROM player_stats_daily d
        LEFT JOIN hive_servers hs
               ON hs.hive_id   = d.hive_id
              AND hs.server_id = d.server_id
        GROUP BY d.hive_id, COALESCE(NULLIF(hs.gear_group, ''), 'ALPHA'), d.player_uid,
                 CONCAT('M', DATE_FORMAT(d.stat_date, '%Y%m'))
    ) t
    CROSS JOIN (
        SELECT 'kills' AS name UNION ALL SELECT 'deaths' UNION ALL SELECT 'playtime_s'
        UNION ALL SELECT 'money_earned' UNION ALL SELECT 'money_spent'
        UNION ALL SELECT 'distance_m' UNION ALL SELECT 'longest_life_s'
        UNION ALL SELECT 'hvt_kills' UNION ALL SELECT 'missions'
    ) n
) x
WHERE x.v > 0
ON DUPLICATE KEY UPDATE value = VALUES(value);
