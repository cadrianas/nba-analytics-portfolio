-- ============================================================================
-- QUERY 9: HIGHEST SCORING GAMES - Notable High-Scoring Contests
-- ============================================================================
-- What it answers: What were the highest-scoring games in NBA history?
-- Technique: Combined scoring calculation, filtering, sorting
-- ============================================================================
 
SELECT 
    game_date,
    season_id,
    team_name_home,
    pts_home,
    team_name_away,
    pts_away,
    (pts_home + pts_away) as total_points,
    ABS(pts_home - pts_away) as point_margin,
    CASE 
        WHEN pts_home > pts_away THEN team_name_home
        ELSE team_name_away
    END as winner,
    season_type
FROM game
WHERE pts_home > 0 AND pts_away > 0
ORDER BY total_points DESC
LIMIT 30;