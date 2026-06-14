-- ============================================================================
-- QUERY 10: PLAYER USAGE - Ball Dominance Leaders (FGA per Game)
-- ============================================================================
-- What it answers: Which players attempt the most field goals per game?
-- Technique: RANK() window function, per-game metrics, usage ranking
-- ============================================================================
 
SELECT 
    player1_name as player_name,
    COUNT(DISTINCT game_id) as games,
    COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as fga,
    COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as fgm,
    COUNT(CASE WHEN eventmsgtype = 3 THEN 1 END) as fta,
    COUNT(CASE WHEN eventmsgtype = 5 THEN 1 END) as turnovers,
    ROUND(COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) * 1.0 / COUNT(DISTINCT game_id), 1) as fga_per_game,
    ROUND(COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) * 100.0 / 
          NULLIF(COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END), 0), 1) as fg_pct,
    RANK() OVER (ORDER BY COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) DESC) as usage_rank
FROM play_by_play
WHERE player1_name IS NOT NULL AND player1_name != 'NULL'
GROUP BY player1_name
HAVING COUNT(DISTINCT game_id) >= 50
ORDER BY fga DESC
LIMIT 30;