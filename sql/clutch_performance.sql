-- ============================================================================
-- QUERY 6: CLUTCH PERFORMANCE - 4th Quarter vs Season Average
-- ============================================================================
-- What it answers: Which players perform best in the 4th quarter?
-- Technique: CTEs, period filtering, performance comparison
-- ============================================================================
 
WITH q4_stats AS (
    SELECT 
        player1_name as player_name,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as q4_fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as q4_fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL AND (period = 4 OR period > 4)
    GROUP BY player1_name
    HAVING COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) >= 30
),
season_stats AS (
    SELECT 
        player1_name as player_name,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as season_fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as season_fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL
    GROUP BY player1_name
)
SELECT 
    q4.player_name,
    ROUND(q4.q4_fgm * 100.0 / NULLIF(q4.q4_fga, 0), 1) as q4_fg_pct,
    ROUND(s.season_fgm * 100.0 / NULLIF(s.season_fga, 0), 1) as season_fg_pct,
    ROUND((q4.q4_fgm * 100.0 / NULLIF(q4.q4_fga, 0)) - 
          (s.season_fgm * 100.0 / NULLIF(s.season_fga, 0)), 1) as clutch_advantage
FROM q4_stats q4
JOIN season_stats s ON q4.player_name = s.player_name
WHERE s.season_fga >= 100
ORDER BY clutch_advantage DESC
LIMIT 20;