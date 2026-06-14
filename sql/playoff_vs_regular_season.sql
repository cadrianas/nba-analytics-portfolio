-- ============================================================================
-- QUERY 5: PLAYOFF VS REGULAR SEASON - Performance Variance by Player
-- ============================================================================
-- What it answers: How do players perform differently in playoffs?
-- Technique: CTEs (WITH clause), game_id pattern matching, JOINs
-- ============================================================================
 
WITH regular_season AS (
    SELECT 
        player1_name as player_name,
        COUNT(DISTINCT game_id) as rs_games,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as rs_fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as rs_fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL 
      AND game_id LIKE '0021%'
    GROUP BY player1_name
    HAVING COUNT(DISTINCT game_id) >= 50
),
playoffs AS (
    SELECT 
        player1_name as player_name,
        COUNT(DISTINCT game_id) as playoff_games,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as playoff_fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as playoff_fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL 
      AND game_id LIKE '004%'
    GROUP BY player1_name
    HAVING COUNT(DISTINCT game_id) >= 10
)
SELECT 
    rs.player_name,
    rs.rs_games,
    ROUND(rs.rs_fgm * 100.0 / NULLIF(rs.rs_fga, 0), 1) as rs_fg_pct,
    p.playoff_games,
    ROUND(p.playoff_fgm * 100.0 / NULLIF(p.playoff_fga, 0), 1) as playoff_fg_pct,
    ROUND((p.playoff_fgm * 100.0 / NULLIF(p.playoff_fga, 0)) - 
          (rs.rs_fgm * 100.0 / NULLIF(rs.rs_fga, 0)), 1) as fg_pct_change
FROM regular_season rs
JOIN playoffs p ON rs.player_name = p.player_name
ORDER BY fg_pct_change DESC
LIMIT 30;