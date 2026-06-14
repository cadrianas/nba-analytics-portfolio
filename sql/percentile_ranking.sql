-- ============================================================================
-- QUERY 4: PERCENTILE RANKING - Top Scorers by Efficiency Percentile
-- ============================================================================
-- What it answers: What percentile is each player in for scoring efficiency?
-- Technique: PERCENT_RANK() window function, player efficiency metrics
-- ============================================================================

WITH player_stats AS (
    SELECT 
        player1_name as player_name,
        COUNT(DISTINCT game_id) as games,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL AND player1_name != 'NULL'
    GROUP BY player1_name
    HAVING COUNT(DISTINCT game_id) >= 50
)
SELECT 
    player_name,
    games,
    fgm,
    ROUND(fgm * 100.0 / NULLIF(fga, 0), 1) as fg_pct,
    ROUND(fgm * 1.0 / games, 2) as fgm_per_game,
    ROUND(PERCENT_RANK() OVER (ORDER BY fgm) * 100, 1) as fgm_percentile,
    ROUND(PERCENT_RANK() OVER (ORDER BY (fgm * 100.0 / NULLIF(fga, 0))) * 100, 1) as fg_pct_percentile
FROM player_stats
WHERE fga > 0
ORDER BY fgm DESC
LIMIT 30;