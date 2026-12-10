-- ============================
-- 1. Independent tables (no FKs)
-- ============================

CREATE TABLE circuits (
    circuitId   INTEGER PRIMARY KEY,
    circuitRef  VARCHAR(100),
    name        VARCHAR(200),
    location    VARCHAR(100),
    country     VARCHAR(100),
    lat         NUMERIC(10,6),
    lng         NUMERIC(10,6),
    alt         INTEGER,
    url         VARCHAR(300)
);

CREATE TABLE drivers (
    driverId    INTEGER PRIMARY KEY,
    driverRef   VARCHAR(100),
    number      INTEGER,
    code        VARCHAR(10),
    forename    VARCHAR(100),
    surname     VARCHAR(100),
    dob         DATE,
    nationality VARCHAR(100),
    url         VARCHAR(300)
);

CREATE TABLE constructors (
    constructorId   INTEGER PRIMARY KEY,
    constructorRef  VARCHAR(100),
    name            VARCHAR(200),
    nationality     VARCHAR(100),
    url             VARCHAR(300)
);

CREATE TABLE status (
    statusId    INTEGER PRIMARY KEY,
    status      VARCHAR(100)
);

CREATE TABLE seasons (
    year        INTEGER PRIMARY KEY,
    url         VARCHAR(300)
);

-- ============================
-- 2. Depends on circuits
-- ============================

CREATE TABLE races (
    raceId      INTEGER PRIMARY KEY,
    year        INTEGER REFERENCES seasons(year),
    round       INTEGER,
    circuitId   INTEGER REFERENCES circuits(circuitId),
    name        VARCHAR(200),
    date        DATE,
    time        TIME,
    url         VARCHAR(300),
    fp1_date    DATE,
    fp1_time    TIME,
    fp2_date    DATE,
    fp2_time    TIME,
    fp3_date    DATE,
    fp3_time    TIME,
    quali_date  DATE,
    quali_time  TIME,
    sprint_date DATE,
    sprint_time TIME
);

-- ============================
-- 3. Depends on races, drivers, constructors, status
-- ============================

CREATE TABLE results (
    resultId        INTEGER PRIMARY KEY,
    raceId          INTEGER REFERENCES races(raceId),
    driverId        INTEGER REFERENCES drivers(driverId),
    constructorId   INTEGER REFERENCES constructors(constructorId),
    number          INTEGER,
    grid            INTEGER,
    position        INTEGER,          -- NULL for DNFs
    positionText    VARCHAR(10),
    positionOrder   INTEGER,
    points          NUMERIC(6,2),
    laps            INTEGER,
    time            VARCHAR(50),
    milliseconds    INTEGER,
    fastestLap      INTEGER,
    rank            INTEGER,
    fastestLapTime  VARCHAR(20),
    fastestLapSpeed NUMERIC(8,3),
    statusId        INTEGER REFERENCES status(statusId)
);

CREATE TABLE lap_times (
    raceId      INTEGER REFERENCES races(raceId),
    driverId    INTEGER REFERENCES drivers(driverId),
    lap         INTEGER,
    position    INTEGER,
    time        VARCHAR(20),
    milliseconds INTEGER,
    PRIMARY KEY (raceId, driverId, lap)
);

CREATE TABLE pit_stops (
    raceId      INTEGER REFERENCES races(raceId),
    driverId    INTEGER REFERENCES drivers(driverId),
    stop        INTEGER,
    lap         INTEGER,
    time        TIME,
    duration    VARCHAR(20),
    milliseconds INTEGER,
    PRIMARY KEY (raceId, driverId, stop)
);

CREATE TABLE qualifying (
    qualifyId       INTEGER PRIMARY KEY,
    raceId          INTEGER REFERENCES races(raceId),
    driverId        INTEGER REFERENCES drivers(driverId),
    constructorId   INTEGER REFERENCES constructors(constructorId),
    number          INTEGER,
    position        INTEGER,
    q1              VARCHAR(20),
    q2              VARCHAR(20),
    q3              VARCHAR(20)
);

CREATE TABLE driver_standings (
    driverStandingsId  INTEGER PRIMARY KEY,
    raceId              INTEGER REFERENCES races(raceId),
    driverId            INTEGER REFERENCES drivers(driverId),
    points              NUMERIC(6,2),
    position            INTEGER,
    positionText        VARCHAR(10),
    wins                INTEGER
);

CREATE TABLE constructor_standings (
    constructorStandingsId INTEGER PRIMARY KEY,
    raceId                  INTEGER REFERENCES races(raceId),
    constructorId           INTEGER REFERENCES constructors(constructorId),
    points                  NUMERIC(6,2),
    position                INTEGER,
    positionText            VARCHAR(10),
    wins                    INTEGER
);

CREATE TABLE constructor_results (
    constructorResultsId   INTEGER PRIMARY KEY,
    raceId                  INTEGER REFERENCES races(raceId),
    constructorId           INTEGER REFERENCES constructors(constructorId),
    points                  NUMERIC(6,2),
    status                  VARCHAR(50)
);

CREATE TABLE sprint_results (
    resultId        INTEGER PRIMARY KEY,
    raceId          INTEGER REFERENCES races(raceId),
    driverId        INTEGER REFERENCES drivers(driverId),
    constructorId   INTEGER REFERENCES constructors(constructorId),
    number          INTEGER,
    grid            INTEGER,
    position        INTEGER,
    positionText    VARCHAR(10),
    positionOrder   INTEGER,
    points          NUMERIC(6,2),
    laps            INTEGER,
    time            VARCHAR(50),
    milliseconds    INTEGER,
    fastestLap      INTEGER,
    fastestLapTime  VARCHAR(20),
    statusId        INTEGER REFERENCES status(statusId)
);

-- ============================================================
-- SECTION 1: WINDOW FUNCTIONS — RANKING
-- ============================================================

-- Task 1: Rank drivers by points within each season (RANK vs DENSE_RANK,
-- show where they diverge).

select 
	concat(d.forename, ' ', d.surname) as fullname,
	rank() over (partition by r.raceid order by ds.points desc) as pos_rank,
	dense_rank() over (partition by r.raceid order by ds.points desc) as pos_dense_rank
from driver_standings as ds
join drivers as d
	on ds.driverid = d.driverid
join races r
	on ds.raceid =r.raceid;
	
-- Task 2: rank constructors by championship standing after each race

select 
	c.name,
	cs.points,
	rank() over ( partition by cs.raceid order by cs.points desc),
	dense_rank() over ( partition by cs.raceid order by cs.points desc)
from constructors as c 
join constructor_standings as cs
	on c.constructorid = cs.constructorid;


-- Task 3: Rank drivers by fastest lap time within each race.

-- Task 3: Rank drivers by fastest lap time within each race.
with best_laps as (
    select
        raceid,
        driverid,
        min(milliseconds) as fastest_lap_ms
    from lap_times
    group by raceid, driverid
)
select
    concat(d.forename, ' ', d.surname) as fullname,
    bl.raceid,
    bl.fastest_lap_ms,
    rank() over (partition by bl.raceid order by bl.fastest_lap_ms asc) as lap_rank,
    dense_rank() over (partition by bl.raceid order by bl.fastest_lap_ms asc) as lap_dense_rank
from best_laps as bl
join drivers as d
    on bl.driverid = d.driverid
order by bl.raceid, lap_rank;

-- Task 4: For each season, find the driver ranked 2nd in points at every
-- race (mid-table consistency).


-- ============================================================
-- SECTION 2: WINDOW FUNCTIONS — LAG/LEAD
-- ============================================================

-- Task 5: Race-over-race position change per driver (LAG).


-- Task 6: Season-over-season points change per driver (LAG).


-- Task 7: Biggest single-race point swing (LAG/LEAD combined).


-- Task 8: Points gap to the driver directly ahead in the standings,
-- per race (self-referencing via LAG on ordered standings).


-- Task 9: Grid position vs next race grid position — did qualifying
-- performance carry over?


-- ============================================================
-- SECTION 3: WINDOW FUNCTIONS — RUNNING TOTALS & FRAMES
-- ============================================================

-- Task 10: Cumulative points total per driver across a season.


-- Task 11: Rolling 3-race average finishing position per driver
-- (ROWS BETWEEN 2 PRECEDING AND CURRENT ROW).


-- Task 12: Running count of wins per driver, career-to-date.


-- Task 13: Cumulative constructor points across a season, with the
-- point at which they clinched the title (running total >= closest
-- rival's max possible).


-- ============================================================
-- SECTION 4: WINDOW FUNCTIONS — FIRST_VALUE/LAST_VALUE/NTILE
-- ============================================================

-- Task 14: Each driver's best and worst finish per season.


-- Task 15: Each driver's first career race and most recent race
-- (career span).


-- Task 16: Bucket drivers into quartiles by career points using NTILE.


-- ============================================================
-- SECTION 5: CTEs — MULTI-STEP LOGIC
-- ============================================================

-- Task 17: Drivers who improved their championship rank every season
-- for 3+ consecutive seasons.


-- Task 18: "One-hit wonders" — drivers with exactly one win across
-- their entire career.


-- Task 19: Constructors with the longest active winning streak
-- (consecutive seasons with >=1 win).


-- Task 20: Drivers who won a race from outside the top 5 grid
-- positions — biggest comeback drives.


-- ============================================================
-- SECTION 6: CONDITIONAL AGGREGATION
-- ============================================================

-- Task 21: Podium rate (%) per driver — correct denominator
-- (races entered, not races won).


-- Task 22: DNF rate (%) by constructor, using the status table.


-- Task 23: Compare home-race vs away-race average finish per driver
-- (nationality vs circuit country).


-- Task 24: Pole-to-win conversion rate per driver (grid = 1 -> position = 1).


-- ============================================================
-- SECTION 7: SELF-JOINS
-- ============================================================

-- Task 25: Compare teammates' points within the same race/season.


-- Task 26: Head-to-head qualifying record between two drivers who
-- were teammates.


-- ============================================================
-- SECTION 8: DATE/TIME & CROSS-TABLE AGGREGATION
-- ============================================================

-- Task 27: Average pit stop duration by season and its
-- season-over-season % change.


-- Task 28: Average number of pit stops per race by season
-- (strategy evolution over time).


-- ============================================================
-- SECTION 9: PERCENTAGE/RATIO TRAPS
-- ============================================================

-- Task 29: Win rate by era (pre-2010 vs post-2010) — constructor level,
-- watch the denominator (races entered, not races run overall).


-- Task 30: Points-per-race efficiency by constructor era, normalized
-- for the points-system changes (pre-2010 vs post-2010 scoring was
-- different — decide how you'll handle that and justify it).