-- ============================================================================
-- QUERY 2: PEER COMPARISON - Top Scorers by Season
-- ============================================================================
-- What it answers: Who are the highest scoring players?
-- Window function: RANK() for player rankings
-- ============================================================================

SELECT 
    player1_name as player_name,
    COUNT(DISTINCT game_id) as games,
    COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as fgm,
    COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as fga,
    ROUND(COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) * 100.0 / 
          NULLIF(COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END), 0), 1) as fg_pct,
    RANK() OVER (ORDER BY COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) DESC) as fgm_rank
FROM play_by_play
WHERE player1_name IS NOT NULL AND player1_name != 'NULL'
GROUP BY player1_name
HAVING COUNT(DISTINCT game_id) >= 100
ORDER BY fgm DESC
LIMIT 20;