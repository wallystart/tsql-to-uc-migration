-- ============================================================================
-- Source     : input/views/dbo.vw_DailyTripStats.sql (view)
-- Target     : dev_catalog.sandbox.vw_daily_trip_stats (view)
-- Status     : BLOCKED-SOURCE + REVIEW
-- Depends on : todo_source.dbo.trips, dev_catalog.sandbox.fn_trip_minutes
-- Changes    : DATENAME(weekday) changed to date_format 'EEEE'. The names are in English.
--              REVIEW G11: the weekday name depends on the locale.
--              G07: integer division changed to div.
--              G08: AVG of INT stays INT.
--              G11: dayofweek gives 1 for Sunday, as DATEFIRST 7.
-- ============================================================================
CREATE OR REPLACE VIEW dev_catalog.sandbox.vw_daily_trip_stats
COMMENT 'Migrated from dbo.vw_DailyTripStats'
AS
SELECT
  CAST(t.tpep_pickup_datetime AS DATE)                                         AS trip_date,
  date_format(t.tpep_pickup_datetime, 'EEEE')                                  AS weekday_name,  -- REVIEW: G11 the locale of the two sessions must be English
  dayofweek(t.tpep_pickup_datetime)                                            AS weekday_number,  -- REVIEW: G11 assumes DATEFIRST 7
  count(*)                                                                   AS trips,
  sum(CAST(t.fare_amount AS DECIMAL(12,2)))                                   AS total_fare,
  CAST(avg(dev_catalog.sandbox.fn_trip_minutes(t.tpep_pickup_datetime, t.tpep_dropoff_datetime)) AS INT)
                                                                             AS avg_minutes,
  -- SOURCE-ISSUE: integer division cuts the percentage. A day with less than 1 percent shows 0.
  sum(CASE WHEN t.trip_distance = 0 THEN 1 ELSE 0 END) * 100 div count(*)     AS pct_zero_distance
FROM todo_source.dbo.trips AS t
GROUP BY
  CAST(t.tpep_pickup_datetime AS DATE),
  date_format(t.tpep_pickup_datetime, 'EEEE'),
  dayofweek(t.tpep_pickup_datetime);
