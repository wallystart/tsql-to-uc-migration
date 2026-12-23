-- Source: NycTaxi.dbo.vw_DailyTripStats (input/views)
-- Target: dev_catalog.sandbox.vw_daily_trip_stats
-- Status: AUTO
-- Depends on: dev_catalog.sandbox.trips_test, dev_catalog.sandbox.fn_trip_minutes
-- Changes:
--   DATENAME(weekday) changed to date_format(..., 'EEEE').
--   G11: DATEPART(weekday) changed to dayofweek. DATEFIRST is 7, so the numbers are the same.
--   G07: int / int changed to div.
--   G08: AVG of INT changed to CAST(avg(x) AS INT). It cuts toward zero, as T-SQL (semantics.integer_avg keep_int, decision 15).

CREATE OR REPLACE VIEW dev_catalog.sandbox.vw_daily_trip_stats
COMMENT 'Migrated from dbo.vw_DailyTripStats'
AS
SELECT
  CAST(tpep_pickup_datetime AS DATE)                                                AS trip_date,
  date_format(tpep_pickup_datetime, 'EEEE')                                         AS weekday_name,
  dayofweek(tpep_pickup_datetime)                                                   AS weekday_number,
  count(*)                                                                          AS trips,
  sum(CAST(fare_amount AS DECIMAL(12,2)))                                           AS total_fare,
  CAST(avg(dev_catalog.sandbox.fn_trip_minutes(tpep_pickup_datetime, tpep_dropoff_datetime)) AS INT) AS avg_minutes,  -- G08 keep_int
  sum(CASE WHEN trip_distance = 0 THEN 1 ELSE 0 END) * 100 div count(*)             AS pct_zero_distance
FROM dev_catalog.sandbox.trips_test
GROUP BY
  CAST(tpep_pickup_datetime AS DATE),
  date_format(tpep_pickup_datetime, 'EEEE'),
  dayofweek(tpep_pickup_datetime);
