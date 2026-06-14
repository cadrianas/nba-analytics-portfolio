-- ============================================================================
-- QUERY 8: SCORING CONSISTENCY - Team Variance Analysis
-- ============================================================================
-- What it answers: Which teams have consistent scoring vs high variance?
-- Technique: UNION to combine home/away records, variance calculation
-- ============================================================================
 
WITH team_scores AS (
    SELECT 
        season_id,
        team_name_home as team,
        team_abbreviation_home as abbreviation,
        pts_home as points
    FROM game
    WHERE season_id >= 42020
    UNION ALL
    SELECT 
        season_id,
        team_name_away as team,
        team_abbreviation_away as abbreviation,
        pts_away as points
    FROM game
    WHERE season_id >= 42020
)
SELECT 
    season_id,
    team,
    abbreviation,
    COUNT(*) as games,
    ROUND(AVG(points), 1) as avg_ppg,
    ROUND(MIN(points), 0) as lowest_game,
    ROUND(MAX(points), 0) as highest_game,
    ROUND(MAX(points) - MIN(points), 0) as point_range
FROM team_scores
GROUP BY season_id, team, abbreviation
ORDER BY season_id DESC, avg_ppg DESC
LIMIT 50;