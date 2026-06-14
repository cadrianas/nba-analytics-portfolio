-- ============================================================================
-- QUERY 3: TEAM OFFENSIVE EFFICIENCY - PPG Rankings (Recent Seasons)
-- ============================================================================
SELECT 
    season_id,
    team_name_home as team,
    COUNT(*) as home_games,
    ROUND(AVG(pts_home), 1) as avg_ppg,
    ROUND(AVG(fg_pct_home), 3) as fg_pct,
    RANK() OVER (PARTITION BY season_id ORDER BY AVG(pts_home) DESC) as ppg_rank
FROM game
WHERE season_type = 'Regular Season'
GROUP BY season_id, team_name_home
ORDER BY season_id DESC, avg_ppg DESC
LIMIT 50;