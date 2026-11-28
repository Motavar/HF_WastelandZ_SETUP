-- ============================================================
-- Step 0095 - copy gear that is only in the old column
-- ============================================================
-- For every player whose gear is in players.inventory and who has no
-- gear record in player_data, this writes that gear to player_data
-- (namespace 'inventory', realm ALPHA). A player who already has a gear
-- record is left as they are.
--
-- Running it again changes nothing.
-- ============================================================

INSERT INTO player_data
    (player_uid, hive_id, share_group, namespace, scope_map,
     server_id, map_name, payload, format_ver)
SELECT p.player_uid, p.hive_id, 'ALPHA', 'inventory', '',
       COALESCE(NULLIF(p.current_server_id, ''), 'unknown'), '',
       p.inventory, 1
FROM players p
WHERE p.inventory IS NOT NULL
  AND p.inventory <> ''
  AND p.inventory <> '[]'
  AND JSON_VALID(p.inventory)
  AND NOT EXISTS (
      SELECT 1 FROM player_data pd
       WHERE pd.player_uid = p.player_uid
         AND pd.hive_id    = p.hive_id
         AND pd.namespace  = 'inventory')
ON DUPLICATE KEY UPDATE player_uid = player_data.player_uid;

-- The weapon a player was holding goes to their position rows that have none.
UPDATE player_sessions s
  JOIN players p
    ON p.player_uid = s.player_uid
   AND p.hive_id    = s.hive_id
   SET s.weapon = p.weapon
 WHERE s.weapon IS NULL
   AND p.weapon IS NOT NULL
   AND p.weapon <> '';
