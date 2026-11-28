-- ============================================================
-- Step 0096 - remove what gateway 1.0.0 replaced
-- ============================================================
-- This step REMOVES data. The gateway runs it only after the admin has
-- answered yes to the upgrade questions and after its checks of steps 0094
-- and 0095 have passed.
--
-- It removes:
--   players.weapon, players.inventory   (gear is in player_data, the weapon
--                                        in hand is in player_sessions)
--   players.pos_x, pos_y, pos_z, rotation_yaw, stance, is_alive
--                                       (position is in player_sessions;
--                                        not every database has these)
--   player_stats_daily                  (its totals are in ranked_values)
--   hf_base_access, hf_bases            (removed only if they have no rows)
--
-- Each part first looks whether the column or table is there, so running
-- the step again changes nothing.
-- ============================================================

-- ---- players.weapon ---------------------------------------------------
SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'weapon');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN weapon', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

-- ---- players.inventory ------------------------------------------------
SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'inventory');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN inventory', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

-- ---- players position columns, where present ----------------------------
SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'pos_x');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN pos_x', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'pos_y');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN pos_y', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'pos_z');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN pos_z', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'rotation_yaw');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN rotation_yaw', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'stance');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN stance', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @c = (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE()
             AND TABLE_NAME = 'players' AND COLUMN_NAME = 'is_alive');
SET @ddl = IF(@c = 1, 'ALTER TABLE players DROP COLUMN is_alive', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

-- ---- player_stats_daily -------------------------------------------------
DROP TABLE IF EXISTS player_stats_daily;

-- ---- hf_base_access, only if it has no rows ------------------------------
SET @c = (SELECT COUNT(*) FROM information_schema.TABLES
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'hf_base_access');
SET @q = IF(@c = 1, 'SELECT COUNT(*) INTO @n FROM hf_base_access', 'SET @n = -1');
PREPARE s FROM @q; EXECUTE s; DEALLOCATE PREPARE s;
SET @ddl = IF(@n = 0, 'DROP TABLE hf_base_access', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

-- ---- hf_bases, only if it has no rows ------------------------------------
SET @c = (SELECT COUNT(*) FROM information_schema.TABLES
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'hf_bases');
SET @q = IF(@c = 1, 'SELECT COUNT(*) INTO @n FROM hf_bases', 'SET @n = -1');
PREPARE s FROM @q; EXECUTE s; DEALLOCATE PREPARE s;
SET @ddl = IF(@n = 0, 'DROP TABLE hf_bases', 'DO 0');
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;
