-- ============================================================================
-- QUERY 7: TEAM DEFENSE - Points Allowed Rankings by Season
-- ============================================================================
-- What it answers: Which teams have the best defense (fewest points allowed)?
-- Technique: RANK() OVER PARTITION BY, team defense metrics
-- ============================================================================
 
SELECT 
    season_id,
    team_name_home as defending_team,
    team_abbreviation_home as abbreviation,
    COUNT(*) as home_games,
    ROUND(AVG(pts_away), 1) as avg_points_allowed,
    ROUND(AVG(fg_pct_away), 3) as opponent_fg_pct,
    ROUND(AVG(fg3_pct_away), 3) as opponent_3pt_pct,
    RANK() OVER (PARTITION BY season_id ORDER BY AVG(pts_away) ASC) as defensive_rank
FROM game
WHERE season_type = 'Regular Season' AND season_id >= 21200
GROUP BY season_id, team_name_home, team_abbreviation_home
HAVING COUNT(*) >= 20
ORDER BY season_id DESC, avg_points_allowed ASC
LIMIT 50;