-- ============================================================
-- WastelandZ Gateway - the database tables
-- ============================================================
-- This file defines every table. The gateway applies it at every start.
--
-- Rules for this file:
--   1. Every statement is CREATE TABLE IF NOT EXISTS, so applying it to
--      a database that already has the tables changes nothing.
--   2. Every table names the same text setting:
--      CHARSET utf8mb4, COLLATE utf8mb4_unicode_ci.
--   3. Nothing here removes or changes data. Changes to existing tables
--      are numbered steps in migrations/.
--
-- The database is chosen by the connection, so there is no USE line and
-- no user name or password here.
-- ============================================================

-- PLAYERS
-- One row per player per hive: name, wallet, bank, team, and the server
-- the player is on now.
CREATE TABLE IF NOT EXISTS players (
  player_uid        VARCHAR(64)  NOT NULL,
  hive_id           VARCHAR(64)  NOT NULL DEFAULT 'default',
  display_name      VARCHAR(128) DEFAULT '',
  money             INT          NOT NULL DEFAULT 0,
  bank              INT          NOT NULL DEFAULT 0,
  faction           VARCHAR(16)  DEFAULT 'GREEN',
  current_server_id VARCHAR(64)  DEFAULT NULL,
  arrival_grace     TINYINT      NOT NULL DEFAULT 0,
  first_join        DATETIME     DEFAULT CURRENT_TIMESTAMP,
  last_seen         DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at        DATETIME     DEFAULT NULL,
  PRIMARY KEY (player_uid, hive_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- PLAYER_SESSIONS
-- One row per player, server, realm and map: position, stance, alive
-- state, the weapon in hand and the vehicle recovery record.
CREATE TABLE IF NOT EXISTS player_sessions (
  player_uid         VARCHAR(64)  NOT NULL,
  server_id          VARCHAR(64)  NOT NULL,
  hive_id            VARCHAR(64)  NOT NULL DEFAULT 'default',
  share_group        VARCHAR(32)  NOT NULL DEFAULT 'ALPHA',
  map_name           VARCHAR(64)  NOT NULL DEFAULT '',
  pos_x              FLOAT        DEFAULT NULL,
  pos_y              FLOAT        DEFAULT NULL,
  pos_z              FLOAT        DEFAULT NULL,
  rotation_yaw       FLOAT        DEFAULT NULL,
  stance             TINYINT      DEFAULT 0,
  is_alive           TINYINT      DEFAULT 1,
  weapon             VARCHAR(256) DEFAULT NULL,
  recover_veh_prefab VARCHAR(256) DEFAULT NULL,
  recover_veh_class  VARCHAR(16)  DEFAULT NULL,
  recover_session_id VARCHAR(64)  DEFAULT NULL,
  boot_session_id    VARCHAR(64)  DEFAULT NULL,
  first_join         DATETIME     DEFAULT CURRENT_TIMESTAMP,
  last_seen          DATETIME     DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (player_uid, hive_id, server_id, share_group, map_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- TRANSACTIONS
-- The money log: one row per change to a wallet.
CREATE TABLE IF NOT EXISTS transactions (
  id             INT           AUTO_INCREMENT PRIMARY KEY,
  player_uid     VARCHAR(64)   NOT NULL,
  hive_id        VARCHAR(64)   NOT NULL DEFAULT 'default',
  server_id      VARCHAR(64)   NOT NULL DEFAULT 'dev-01',
  type           VARCHAR(32)   NOT NULL,
  amount         INT           NOT NULL,
  balance_after  INT           NOT NULL,
  details        VARCHAR(256)  DEFAULT '',
  timestamp      DATETIME      DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_player (player_uid, hive_id),
  INDEX idx_timestamp (timestamp)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- SECURITY_EVENTS
-- One row per security event a game server reports.
CREATE TABLE IF NOT EXISTS security_events (
  id             INT           AUTO_INCREMENT PRIMARY KEY,
  player_uid     VARCHAR(64)   NOT NULL,
  server_id      VARCHAR(64)   NOT NULL DEFAULT 'dev-01',
  hive_id        VARCHAR(64)   NOT NULL DEFAULT 'default',
  display_name   VARCHAR(128)  DEFAULT '',
  event_type     VARCHAR(64)   NOT NULL,
  item_prefab    VARCHAR(256)  DEFAULT '',
  details        VARCHAR(512)  DEFAULT '',
  severity       VARCHAR(16)   DEFAULT 'WARN',
  timestamp      DATETIME      DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_player (player_uid),
  INDEX idx_server (server_id, hive_id),
  INDEX idx_severity (severity),
  INDEX idx_timestamp (timestamp)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- BLACKLIST
-- Bans. scope is 'server', 'hive' or 'global'. is_active 0 is an unban.
CREATE TABLE IF NOT EXISTS blacklist (
  id             INT           AUTO_INCREMENT PRIMARY KEY,
  player_uid     VARCHAR(64)   NOT NULL,
  display_name   VARCHAR(128)  DEFAULT '',
  scope          VARCHAR(16)   NOT NULL DEFAULT 'server',
  server_id      VARCHAR(64)   DEFAULT NULL,
  hive_id        VARCHAR(64)   DEFAULT NULL,
  reason         VARCHAR(256)  DEFAULT '',
  banned_by      VARCHAR(128)  DEFAULT 'system',
  banned_at      DATETIME      DEFAULT CURRENT_TIMESTAMP,
  expires_at     DATETIME      DEFAULT NULL,
  is_active      TINYINT       DEFAULT 1,
  INDEX idx_player (player_uid),
  INDEX idx_scope (scope, server_id, hive_id),
  INDEX idx_active (is_active, expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- HF_PLACEMENTS
-- Objects placed in the world, per server and map. is_active 0 is a
-- removed object.
CREATE TABLE IF NOT EXISTS hf_placements (
  id             BIGINT        AUTO_INCREMENT PRIMARY KEY,
  hive_id        VARCHAR(64)   NOT NULL DEFAULT 'default',
  server_id      VARCHAR(64)   NOT NULL,
  map_name       VARCHAR(64)   NOT NULL,
  carry_class    TINYINT       NOT NULL,
  prefab_path    VARCHAR(255)  NOT NULL,
  pos_x          FLOAT         NOT NULL,
  pos_y          FLOAT         NOT NULL,
  pos_z          FLOAT         NOT NULL,
  yaw            FLOAT         NOT NULL DEFAULT 0,
  pitch          FLOAT         NOT NULL DEFAULT 0,
  roll           FLOAT         NOT NULL DEFAULT 0,
  owner_uid      VARCHAR(64)   NOT NULL,
  placed_at      TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_moved_at  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  is_active      TINYINT(1)    NOT NULL DEFAULT 1,
  base_id        BIGINT        DEFAULT NULL,
  meta           JSON          DEFAULT NULL,
  INDEX idx_server_map (server_id, map_name),
  INDEX idx_owner (owner_uid),
  INDEX idx_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- MONEY_DROPS
-- Money lying in the world, per server and map.
CREATE TABLE IF NOT EXISTS money_drops (
  id            BIGINT       AUTO_INCREMENT PRIMARY KEY,
  hive_id       VARCHAR(64)  NOT NULL DEFAULT 'default',
  server_id     VARCHAR(64)  NOT NULL,
  map_name      VARCHAR(64)  NOT NULL,
  pos_x         FLOAT        NOT NULL,
  pos_y         FLOAT        NOT NULL,
  pos_z         FLOAT        NOT NULL,
  amount        INT          NOT NULL,
  drop_source   VARCHAR(16)  NOT NULL DEFAULT 'death',
  dropper_uid   VARCHAR(64)  DEFAULT '',
  dropper_name  VARCHAR(128) DEFAULT '',
  created_at    DATETIME     DEFAULT CURRENT_TIMESTAMP,
  expires_at    DATETIME     NOT NULL,
  INDEX idx_server_map (server_id, map_name),
  INDEX idx_expires (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- PLAYER_MARKER_PREFS
-- A player's marker settings, per hive.
CREATE TABLE IF NOT EXISTS player_marker_prefs (
  player_uid          VARCHAR(64) NOT NULL,
  hive_id             VARCHAR(64) NOT NULL DEFAULT 'default',
  icon_idx            INT         NOT NULL DEFAULT 4,
  icon_size_px        INT         NOT NULL DEFAULT 48,
  marker_range_m      INT         NOT NULL DEFAULT 5000,
  markers_enabled     TINYINT(1)  NOT NULL DEFAULT 1,
  names_enabled       TINYINT(1)  NOT NULL DEFAULT 1,
  group_only          TINYINT(1)  NOT NULL DEFAULT 0,
  auto_vehicle_swap   TINYINT(1)  NOT NULL DEFAULT 1,
  map_flags           INT         NOT NULL DEFAULT 7,
  updated_at          TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
                                  ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (player_uid, hive_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- PLAYER_DATA
-- Named records per player and realm. namespace is the feature's name
-- (gear is 'inventory'). payload is text the gateway stores and returns
-- unread. scope_map is empty unless the record belongs to one map.
CREATE TABLE IF NOT EXISTS player_data (
  player_uid   VARCHAR(64)  NOT NULL,
  hive_id      VARCHAR(64)  NOT NULL DEFAULT 'default',
  share_group  VARCHAR(32)  NOT NULL DEFAULT 'ALPHA',
  namespace    VARCHAR(32)  NOT NULL,
  scope_map    VARCHAR(64)  NOT NULL DEFAULT '',
  server_id    VARCHAR(64)  NOT NULL,
  map_name     VARCHAR(64)  NOT NULL DEFAULT '',
  payload      MEDIUMTEXT   NOT NULL,
  format_ver   INT          NOT NULL DEFAULT 1,
  owner_dead   TINYINT      NOT NULL DEFAULT 0,
  updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
                            ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (player_uid, hive_id, share_group, namespace, scope_map)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- HIVE_DATA
-- Named records that belong to the hive, not to a player. payload is
-- text the gateway stores and returns unread.
CREATE TABLE IF NOT EXISTS hive_data (
  hive_id      VARCHAR(64)  NOT NULL DEFAULT 'default',
  namespace    VARCHAR(32)  NOT NULL,
  scope        VARCHAR(64)  NOT NULL DEFAULT '',
  server_id    VARCHAR(64)  NOT NULL,
  payload      MEDIUMTEXT   NOT NULL,
  format_ver   INT          NOT NULL DEFAULT 1,
  updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
                            ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (hive_id, namespace, scope)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- HIVE_SERVERS
-- One row per game server that has registered with this hive.
CREATE TABLE IF NOT EXISTS hive_servers (
  hive_id         VARCHAR(64)  NOT NULL DEFAULT 'default',
  server_id       VARCHAR(64)  NOT NULL,
  display_name    VARCHAR(128),
  map_name        VARCHAR(64),
  gear_group      VARCHAR(32),
  garage_group    VARCHAR(32),
  mod_version     VARCHAR(32),
  addon_count     INT          NOT NULL DEFAULT 0,
  addon_hash      VARCHAR(64),
  addon_list      JSON,
  players_online  INT          NOT NULL DEFAULT 0,
  boot_session_id VARCHAR(64),
  started_at      DATETIME,
  last_seen       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
                               ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (hive_id, server_id),
  KEY idx_group (hive_id, gear_group)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- HIVE_SHARE_GROUPS
-- The descriptions of a hive's realms.
CREATE TABLE IF NOT EXISTS hive_share_groups (
  hive_id     VARCHAR(64)  NOT NULL DEFAULT 'default',
  group_name  VARCHAR(32)  NOT NULL,
  description VARCHAR(255),
  updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
                           ON UPDATE CURRENT_TIMESTAMP,
  updated_by  VARCHAR(64),
  PRIMARY KEY (hive_id, group_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- RANKED_VALUES
-- One row is one number that can be ranked: one owner, one realm, one
-- name, one detail, one period. namespace is the feature's name ('stats'
-- is the first). period is D<yyyymmdd>, M<yyyymm>, Y<yyyy> or ALL.
-- idx_top is what a "top N" read uses.
CREATE TABLE IF NOT EXISTS ranked_values (
  hive_id      VARCHAR(64)  NOT NULL DEFAULT 'default',
  share_group  VARCHAR(32)  NOT NULL,
  namespace    VARCHAR(32)  NOT NULL,
  owner_uid    VARCHAR(64)  NOT NULL,
  name         VARCHAR(32)  NOT NULL,
  detail       VARCHAR(32)  NOT NULL DEFAULT '',
  period       VARCHAR(16)  NOT NULL,
  value        BIGINT       NOT NULL DEFAULT 0,
  updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
                            ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (hive_id, share_group, namespace, owner_uid, name, detail, period),
  KEY idx_top (hive_id, share_group, namespace, name, detail, period, value),
  KEY idx_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- RANKED_LAST_BATCH
-- The id of the last list of changes each server sent for each owner, so
-- a list that is sent twice is applied once.
CREATE TABLE IF NOT EXISTS ranked_last_batch (
  hive_id      VARCHAR(64)  NOT NULL DEFAULT 'default',
  namespace    VARCHAR(32)  NOT NULL,
  owner_uid    VARCHAR(64)  NOT NULL,
  server_id    VARCHAR(64)  NOT NULL,
  batch_id     VARCHAR(64)  NOT NULL,
  updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
                            ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (hive_id, namespace, owner_uid, server_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- SCHEMA_MIGRATIONS
-- Which numbered upgrade steps this database has had.
CREATE TABLE IF NOT EXISTS schema_migrations (
  version          INT          NOT NULL,
  name             VARCHAR(128) NOT NULL,
  applied_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  gateway_version  VARCHAR(16),
  PRIMARY KEY (version)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
