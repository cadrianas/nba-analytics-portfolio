-- ============================================================================
-- QUERY 1: CAREER TRAJECTORY - Shaquille O'Neal Scoring Trend
-- ============================================================================
-- What it answers: How does a player's scoring evolve across seasons?
-- Data source: play_by_play (where individual player data is)
-- ============================================================================

SELECT 
    player1_name as player_name,
    SUBSTR(game_id, 1, 4) as season,  -- Extract season from game_id
    COUNT(DISTINCT game_id) as games_played,
    COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as field_goals_made,
    COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as field_goal_attempts,
    ROUND(COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) * 100.0 / 
          NULLIF(COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END), 0), 1) as fg_pct
FROM play_by_play
WHERE player1_name = 'Shaquille O''Neal'
GROUP BY player1_name, SUBSTR(game_id, 1, 4)
ORDER BY season DESC;