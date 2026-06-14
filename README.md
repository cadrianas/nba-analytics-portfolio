# NBA Analytics SQL Portfolio

I’ve worked with SQL for years as part of my R and Python projects, but I wanted to focus on a project where SQL took center stage. I found a Kaggle SQLite database of NBA game data, covering 13.6 million play-by-play records, and set out to answer the questions I was most curious about.

The project includes 10 queries that analyze over 13.6 million play-by-play records from 65,698 games, covering topics from career shooting efficiency to playoff volatility. I’ve documented each query with the techniques used and the results found.

---

## The Dataset

**Source:** [Kaggle — NBA SQLite Database](https://www.kaggle.com/)  
**Database:** `nba.sqlite` — 15 tables, spanning from the 1940s through the 2022-23 season

| Table | Rows | What's in it |
|-------|------|-------------|
| `play_by_play` | 13.6M | Every shot, foul, turnover, and substitution |
| `game` | 65,698 | Box scores with home/away stats per game |
| `player` | ~5,000 | Player metadata |
| `team` | 30 | Team metadata |

There’s one structural detail to note: the `game` table keeps both teams’ stats in a single row, listing home and away side by side. To aggregate team performance, queries need conditional logic like `CASE WHEN team_id_home = ... THEN pts_home ELSE pts_away END` to pick the correct side. You’ll see this pattern used throughout the project.

---

## A Note on the ID Fields

Two fields in this dataset seem like simple numbers or strings, but their encodings aren’t obvious. I figured them out by cross-referencing results, and it’s important to understand them before looking at the queries.

### `season_id`

A 5-digit integer where the **first digit encodes the season type** and the remaining digits encode the **ending year**:

| season_id | What it means |
|-----------|--------------|
| `22023` | 2023-24 Regular Season |
| `22022` | 2022-23 Regular Season |
| `42022` | 2022 Playoffs |
| `32016` | 2017 All-Star Game |

So `WHERE season_id >= 42010` doesn't mean "from 2010 onward". It means **playoff seasons from 2010 onward**. The `2` prefix is regular season, `4` is playoffs, `3` is All-Star.

### `game_id`

A 10-digit string where **digits 5–6 encode the game type**:

| Pattern | Game type |
|---------|-----------|
| `____01______` | Regular season |
| `____02______` | Preseason |
| `____03______` | All-Star |
| `____04______` | Playoffs |

The `play_by_play` table has no `season_type` column. Query 5 uses this directly to split regular season from playoff games:
```sql
WHERE game_id LIKE '____01%'  -- regular season
WHERE game_id LIKE '____04%'  -- playoffs
```

---

## SQL Techniques Demonstrated

| Technique | Used in |
|-----------|---------|
| `RANK()`, `PERCENT_RANK()` window functions | Queries 2, 3, 4, 7, 10 |
| `PARTITION BY` for per-group ranking | Queries 3, 7 |
| CTEs (`WITH` clause) | Queries 4, 5, 6 |
| Conditional aggregation (`CASE WHEN`) | Queries 1, 2, 4, 5, 6, 10 |
| `UNION ALL` for combining home/away records | Query 8 |
| `NULLIF` for safe division | Queries 1, 2, 4, 5, 6, 10 |
| `HAVING` for post-aggregation filtering | Queries 2, 3, 4, 5, 6, 7 |
| `LIKE` pattern matching on encoded IDs | Query 5 |

---

## Queries & Findings

### 1 — Shaquille O'Neal Career Shooting
*Aggregation, `CASE WHEN`, `NULLIF` for safe division*

This is a career profile for a single player, built from event-level data. Shaq made 58.0% of his field goal attempts over 959 games, which is still one of the highest rates for a high-volume scorer. This query shows how to count specific event types (`eventmsgtype = 1` for makes, `IN (1, 2)` for attempts) from raw play-by-play records.

---

### 2 — All-Time Field Goals Made: Top 30 Scorers
*`RANK()` window function, `GROUP BY`, `HAVING`*

| Player | Games | FGM | FG% | Rank |
|--------|-------|-----|-----|------|
| LeBron James | 1,463 | 14,622 | 50.2% | 1 |
| Kobe Bryant | 1,300 | 11,293 | 44.7% | 2 |
| Dirk Nowitzki | 1,436 | 10,618 | 46.9% | 3 |
| Tim Duncan | 1,405 | 10,318 | 50.5% | 4 |
| Kevin Durant | 1,018 | 9,587 | 49.4% | 5 |

LeBron’s lead is substantial; he has made 3,329 more field goals than Kobe, even though both played at a high level. Shaq is 11th with 58.0% efficiency, the highest in the top 15 by a wide margin.

---

### 3 — Team Offensive Efficiency by Season
*`RANK() OVER (PARTITION BY season_id ...)`, team-level aggregation*

| Season | Team | Avg PPG | Rank |
|--------|------|---------|------|
| 2022-23 | Sacramento Kings | 123.4 | 1 |
| 2022-23 | OKC Thunder | 120.8 | 2 |
| 2022-23 | Boston Celtics | 120.5 | 3 |
| 2021-22 | Memphis Grizzlies | 117.3 | 1 |
| 2021-22 | Utah Jazz | 116.8 | 2 |

The 2022-23 Sacramento Kings led the league with 123.4 points per game, their best offensive season in decades and the year they broke a 17-year playoff drought. Using `PARTITION BY season_id` makes sure rankings reset each season instead of being calculated across all years.

---

### 4 — Scoring Efficiency Percentiles
*`PERCENT_RANK()`, CTE for pre-filtering*

| Player | FGM | FG% | Volume Percentile | Efficiency Percentile |
|--------|-----|-----|------------------|-----------------------|
| LeBron James | 14,622 | 50.2% | 100.0 | 86.2 |
| Shaquille O'Neal | 8,246 | 58.0% | 99.4 | 97.1 |
| Dwight Howard | 6,771 | 58.8% | 98.7 | 97.6 |
| Allen Iverson | 8,069 | 42.4% | 99.3 | 38.0 |

The gap between Iverson and Shaq tells the real story. Iverson is in the 99th percentile for volume but only the 38th for efficiency. Shaq is in the 97th for both — elite usage *and* elite conversion. `PERCENT_RANK()` makes that contrast immediate in a way raw numbers don't.

---

### 5 — Playoff vs. Regular Season Shooting
*Two CTEs joined on player name, `LIKE` pattern matching on `game_id`*

| Player | RS FG% | Playoff FG% | Δ |
|--------|--------|-------------|---|
| Luke Kornet | 40.0% | 84.6% | +44.6 |
| Gary Payton II | 41.7% | 65.3% | +23.6 |
| Greg Stiemsma | 57.2% | 75.0% | +17.8 |

The biggest playoff improvements come from role players and bigs, not stars. In the playoffs, these players usually get fewer but higher-quality shots, often in matchups set up by coaches. Stars’ shot patterns don’t change as much between regular season and playoffs. Using two separate CTEs—one for regular season and one for playoffs—keeps the logic clear and easy to check.

---

### 6 — Clutch Shooting: 4th Quarter vs. Season Average
*Two CTEs, period filtering, percentage-point delta*

| Player | Q4 FG% | Season FG% | Clutch Advantage |
|--------|--------|------------|-----------------|
| Johnathan Williams | 73.0% | 58.2% | +14.8 |
| Max Christie | 51.3% | 39.3% | +12.0 |
| Hasheem Thabeet | 66.1% | 55.7% | +10.4 |

Once again, role players stand out. Players who only play in the fourth quarter when the matchup is favorable tend to shoot better, since they avoid the toughest situations. This is an important reminder for any “clutch performance” metric: who you include in the sample matters.

---

### 7 — Team Defense: Points Allowed Per Game
*`RANK() OVER (PARTITION BY season_id ORDER BY AVG(pts_away) ASC)`*

| Season | Team | Avg Pts Allowed | Defensive Rank |
|--------|------|----------------|---------------|
| 2022-23 | Cleveland Cavaliers | 105.0 | 1 |
| 2022-23 | Memphis Grizzlies | 109.2 | 2 |
| 2021-22 | Dallas Mavericks | 102.1 | 1 |
| 2021-22 | Golden State Warriors | 103.1 | 2 |

The 2021-22 Dallas Mavericks gave up only 102.1 points per home game, the best in both seasons. That same year, Golden State ranked second in defense and won the championship, which also shows up as a top-3 offense in Query 3. Sorting with `ORDER BY` in ascending order means a lower score gets a better rank.

---

### 8 — Playoff Scoring Consistency: Range Analysis
*`UNION ALL` to merge home and away into one series*

Instead of looking at home and away games separately, `UNION ALL` combines both into a single `points` column, making each game one observation. This approach removes any bias from playing at home or away when calculating the range.

| Season | Team | Avg PPG | Lowest | Highest | Range |
|--------|------|---------|--------|---------|-------|
| 2022 Playoffs | Milwaukee Bucks | 118.8 | 99 | 138 | 39 |
| 2022 Playoffs | Boston Celtics | 112.0 | 84 | 129 | 45 |
| 2022 Playoffs | Brooklyn Nets | 92.5 | 84 | 101 | 17 |
| 2020 Playoffs | Brooklyn Nets | 112.5 | 83 | 141 | 58 |

The 2020 Brooklyn Nets had the widest scoring range in the data at 58 points. That Durant-led team could score 141 on a good night or just 83 on a bad one. In contrast, the 2022 Nets had the narrowest range at 17, scoring within a tight, low band before being swept. These are two very different ways a team can struggle.

---

### 9 — Highest-Scoring Games Ever
*Combined scoring arithmetic, `ABS()` for margin, `CASE WHEN` for winner*

| Date | Matchup | Total | Type |
|------|---------|-------|------|
| 2017-02-19 | West vs. East All-Stars | 374 | All-Star |
| 1983-12-13 | Denver vs. Detroit | 370 | Regular Season |
| 2023-02-24 | Clippers vs. Kings | 351 | Regular Season |
| 2019-03-01 | Hawks vs. Bulls | 329 | Regular Season |

**One data quality note:** All-Star games appear twice in the raw results. The dataset has duplicate rows tagged both `All-Star` and `All Star` (a hyphen inconsistency). In production I'd filter with `WHERE season_type NOT IN ('All-Star', 'All Star')` or use `season_id LIKE '3%'` to exclude them cleanly.

If you leave out All-Star games, the highest-scoring regular season game ever was Denver vs. Detroit in 1983, with 370 points—not a product of today’s fast-paced style. Many of the top-scoring games are from the 1980s and early 1990s, which challenges the idea that only modern basketball is high-scoring.

---

### 10 — Ball Dominance: FGA Leaders With Context
*`RANK()`, per-game rate, multi-metric output*

| Player | Games | FGA | FGA/Game | FG% | Turnovers | Usage Rank |
|--------|-------|-----|----------|-----|-----------|-----------|
| LeBron James | 1,463 | 29,121 | 19.9 | 50.2% | 5,190 | 1 |
| Kobe Bryant | 1,300 | 25,263 | 19.4 | 44.7% | 3,756 | 2 |
| Russell Westbrook | 1,055 | 19,460 | 18.4 | 43.5% | 4,308 | 6 |
| Allen Iverson | 860 | 19,021 | 22.1 | 42.4% | 3,044 | 10 |
| Shaquille O'Neal | 959 | 14,218 | 14.8 | 58.0% | 2,468 | 26 |

LeBron leads in total shot attempts, while Iverson takes the most per game at 22.1. Westbrook stands out for turnovers, with 4,308 over 1,055 games (4.1 per game), the highest in the top 30. Shaq is 26th in usage but first in efficiency, showing that shot volume doesn’t tell the whole story. Including free-throw attempts and turnovers along with FGA gives a better sense of who really controls the ball.

