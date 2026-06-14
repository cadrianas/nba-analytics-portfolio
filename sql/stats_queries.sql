-- ============================================================================
-- NBA ANALYTICS PORTFOLIO - CORRECTED QUERIES
-- Working with actual nba.sqlite schema
-- game table = TEAM stats only
-- play_by_play = individual player actions
-- common_player_info = player biographical data
-- ============================================================================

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

-- ============================================================================
-- QUERY 2: PEER COMPARISON - Top Scorers by Season
-- ============================================================================
-- What it answers: Who are the highest scoring players?
-- Window function: RANK() for player rankings
-- ============================================================================

WITH player_scoring AS (
    SELECT 
        player1_name as player_name,
        SUBSTR(game_id, 1, 4) as season,
        COUNT(DISTINCT game_id) as games,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL AND player1_name != 'NULL'
    GROUP BY player1_name, SUBSTR(game_id, 1, 4)
    HAVING COUNT(DISTINCT game_id) >= 40  -- Min 40 games
)
SELECT 
    player_name,
    season,
    games,
    fgm as field_goals_made,
    fga as field_goal_attempts,
    ROUND(fgm * 100.0 / NULLIF(fga, 0), 1) as fg_pct,
    RANK() OVER (PARTITION BY season ORDER BY fgm DESC) as fgm_rank,
    RANK() OVER (PARTITION BY season ORDER BY (fgm * 100.0 / NULLIF(fga, 0)) DESC) as fg_pct_rank
FROM player_scoring
WHERE season >= '2000'
ORDER BY season DESC, fgm DESC
LIMIT 50;

-- ============================================================================
-- QUERY 3: TEAM OFFENSIVE EFFICIENCY - Points Per Game
-- ============================================================================
-- What it answers: Which teams score the most?
-- Data source: game table (team aggregate stats)
-- ============================================================================

SELECT 
    season_id as season,
    team_name_home as team,
    team_abbreviation_home as abbreviation,
    COUNT(*) as home_games,
    ROUND(AVG(pts_home), 1) as avg_ppg_home,
    ROUND(AVG(fg_pct_home), 3) as avg_fg_pct_home,
    ROUND(AVG(fg3_pct_home), 3) as avg_3pt_pct_home,
    ROUND(AVG(ast_home), 1) as avg_assists_home,
    RANK() OVER (PARTITION BY season_id ORDER BY AVG(pts_home) DESC) as ppg_rank
FROM game
WHERE season_type = 'Regular Season' AND season_id >= '2000'
GROUP BY season_id, team_name_home, team_abbreviation_home
HAVING COUNT(*) >= 20  -- Min 20 games
ORDER BY season_id DESC, avg_ppg_home DESC
LIMIT 50;

-- ============================================================================
-- QUERY 4: PERCENTILE RANKING - Player Scoring Distribution
-- ============================================================================
-- What it answers: What percentile are top scorers in?
-- Window function: PERCENT_RANK() for percentile calculation
-- ============================================================================

WITH player_totals AS (
    SELECT 
        player1_name as player_name,
        SUBSTR(game_id, 1, 4) as season,
        COUNT(DISTINCT game_id) as games,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as total_fgm
    FROM play_by_play
    WHERE player1_name IS NOT NULL AND player1_name != 'NULL'
    GROUP BY player1_name, SUBSTR(game_id, 1, 4)
    HAVING COUNT(DISTINCT game_id) >= 30
)
SELECT 
    player_name,
    season,
    games,
    total_fgm,
    ROUND(total_fgm * 1.0 / games, 1) as fgm_per_game,
    ROUND(PERCENT_RANK() OVER (PARTITION BY season ORDER BY total_fgm) * 100, 1) as fgm_percentile,
    ROUND(PERCENT_RANK() OVER (ORDER BY total_fgm) * 100, 1) as league_fgm_percentile
FROM player_totals
WHERE season >= '2010'
ORDER BY season DESC, total_fgm DESC
LIMIT 30;

-- ============================================================================
-- QUERY 5: PLAYOFF VS REGULAR SEASON - Performance Comparison
-- ============================================================================
-- What it answers: How does player performance change in playoffs?
-- ============================================================================

WITH regular_season AS (
    SELECT 
        player1_name as player_name,
        COUNT(DISTINCT game_id) as rs_games,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as rs_fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as rs_fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL 
      AND game_id LIKE '____01%'  -- Regular season games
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
      AND game_id LIKE '____04%'  -- Playoff games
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
          (rs.rs_fgm * 100.0 / NULLIF(rs.rs_fga, 0)), 1) as fg_pct_change,
    ROUND(p.playoff_fgm * 1.0 / p.playoff_games - rs.rs_fgm * 1.0 / rs.rs_games, 1) as fgm_per_game_change
FROM regular_season rs
JOIN playoffs p ON rs.player_name = p.player_name
ORDER BY fg_pct_change DESC
LIMIT 30;

-- ============================================================================
-- QUERY 6: CLUTCH PERFORMANCE - Fourth Quarter Excellence
-- ============================================================================
-- What it answers: Which players perform best in the 4th quarter?
-- ============================================================================

WITH q4_stats AS (
    SELECT 
        player1_name as player_name,
        COUNT(DISTINCT game_id) as q4_games,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as q4_fgm,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as q4_fga
    FROM play_by_play
    WHERE player1_name IS NOT NULL 
      AND (period = 4 OR period > 4)  -- 4th quarter or OT
    GROUP BY player1_name
    HAVING COUNT(DISTINCT game_id) >= 30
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
    q4.q4_games,
    ROUND(q4.q4_fgm * 100.0 / NULLIF(q4.q4_fga, 0), 1) as q4_fg_pct,
    ROUND(s.season_fgm * 100.0 / NULLIF(s.season_fga, 0), 1) as season_fg_pct,
    ROUND((q4.q4_fgm * 100.0 / NULLIF(q4.q4_fga, 0)) - 
          (s.season_fgm * 100.0 / NULLIF(s.season_fga, 0)), 1) as clutch_advantage
FROM q4_stats q4
JOIN season_stats s ON q4.player_name = s.player_name
WHERE s.season_fga >= 100  -- Meaningful sample
ORDER BY clutch_advantage DESC
LIMIT 20;

-- ============================================================================
-- QUERY 7: TEAM DEFENSE - Points Allowed Per Game
-- ============================================================================
-- What it answers: Which teams have the best defense?
-- ============================================================================

SELECT 
    season_id as season,
    team_name_away as opponent,  -- Flip perspective: who did they face
    team_abbreviation_away,
    COUNT(*) as away_games,
    ROUND(AVG(pts_away), 1) as avg_points_allowed,
    ROUND(AVG(fg_pct_away), 3) as opponent_fg_pct,
    ROUND(AVG(fg3_pct_away), 3) as opponent_3pt_pct,
    RANK() OVER (PARTITION BY season_id ORDER BY AVG(pts_away) ASC) as defensive_rank
FROM game
WHERE season_type = 'Regular Season' AND season_id >= '2010'
GROUP BY season_id, team_name_away, team_abbreviation_away
HAVING COUNT(*) >= 20
ORDER BY season_id DESC, avg_points_allowed ASC
LIMIT 50;

-- ============================================================================
-- QUERY 8: SCORING CONSISTENCY - Team Variance Analysis
-- ============================================================================
-- What it answers: Which teams have consistent vs explosive scoring?
-- ============================================================================

WITH team_scores AS (
    SELECT 
        season_id,
        team_name_home as team,
        team_abbreviation_home as abbreviation,
        pts_home as points
    FROM game
    WHERE season_id >= '2015'
    UNION ALL
    SELECT 
        season_id,
        team_name_away as team,
        team_abbreviation_away as abbreviation,
        pts_away as points
    FROM game
    WHERE season_id >= '2015'
)
SELECT 
    season_id as season,
    team,
    abbreviation,
    COUNT(*) as games,
    ROUND(AVG(points), 1) as avg_ppg,
    ROUND(MIN(points), 0) as lowest_game,
    ROUND(MAX(points), 0) as highest_game,
    ROUND(MAX(points) - MIN(points), 0) as point_range,
    ROUND(AVG(ABS(points - (SELECT AVG(points) FROM team_scores ts2 
                           WHERE ts2.team = team_scores.team 
                           AND ts2.season_id = team_scores.season_id))), 1) as avg_deviation
FROM team_scores
GROUP BY season_id, team, abbreviation
ORDER BY season_id DESC, avg_ppg DESC
LIMIT 50;

-- ============================================================================
-- QUERY 9: HIGHEST SCORING GAMES - Notable Games
-- ============================================================================
-- What it answers: What were the highest scoring games in NBA history?
-- ============================================================================

SELECT 
    game_date,
    season_id as season,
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
    CASE 
        WHEN season_type = 'Playoffs' THEN 'Playoffs'
        ELSE 'Regular Season'
    END as game_type
FROM game
WHERE pts_home > 0 AND pts_away > 0  -- Valid scores
ORDER BY total_points DESC
LIMIT 20;

-- ============================================================================
-- QUERY 10: PLAYER USAGE - Most Active Players
-- ============================================================================
-- What it answers: Which players are most involved in the game?
-- (Most field goal attempts - indicator of usage/ball handling)
-- ============================================================================

WITH player_usage AS (
    SELECT 
        player1_name as player_name,
        SUBSTR(game_id, 1, 4) as season,
        COUNT(DISTINCT game_id) as games,
        COUNT(CASE WHEN eventmsgtype IN (1, 2) THEN 1 END) as field_goal_attempts,
        COUNT(CASE WHEN eventmsgtype = 1 THEN 1 END) as field_goals_made,
        COUNT(CASE WHEN eventmsgtype = 3 THEN 1 END) as free_throw_attempts
    FROM play_by_play
    WHERE player1_name IS NOT NULL AND player1_name != 'NULL'
    GROUP BY player1_name, SUBSTR(game_id, 1, 4)
    HAVING COUNT(DISTINCT game_id) >= 30
)
SELECT 
    player_name,
    season,
    games,
    ROUND(field_goal_attempts * 1.0 / games, 1) as fga_per_game,
    ROUND(field_goals_made * 1.0 / games, 1) as fgm_per_game,
    ROUND(field_goals_made * 100.0 / NULLIF(field_goal_attempts, 0), 1) as fg_pct,
    ROUND(free_throw_attempts * 1.0 / games, 1) as fta_per_game,
    RANK() OVER (PARTITION BY season ORDER BY field_goal_attempts DESC) as usage_rank
FROM player_usage
WHERE season >= '1996'
ORDER BY season DESC, usage_rank
LIMIT 50;

-- ============================================================================
-- BONUS: Simple Reference Queries for Testing
-- ============================================================================

-- See sample data from game table
-- SELECT * FROM game LIMIT 3;

-- See sample player names
-- SELECT DISTINCT player1_name FROM play_by_play WHERE player1_name IS NOT NULL LIMIT 20;

-- Count plays by event type
-- SELECT eventmsgtype, COUNT(*) as count FROM play_by_play GROUP BY eventmsgtype ORDER BY count DESC;

-- ============================================================================
-- END OF CORRECTED QUERIES
-- These queries now work with the actual nba.sqlite schema:
-- ✅ game table: team aggregate stats only
-- ✅ play_by_play table: individual player actions (field goals, FTs, etc.)
-- ✅ common_player_info: player biographical data
-- ============================================================================