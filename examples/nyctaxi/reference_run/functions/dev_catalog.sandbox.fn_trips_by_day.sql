-- Source: NycTaxi.dbo.fnTripsByDay (input/functions)
-- Target: dev_catalog.sandbox.fn_trips_by_day
-- Status: AUTO
-- Depends on: dev_catalog.sandbox.trips_test, dev_catalog.sandbox.fn_trip_minutes
-- Changes:
--   Inline TVF changed to SQL table function with RETURNS TABLE.
--   dbo.Trips changed to dev_catalog.sandbox.trips_test. Columns in snake_case.
--   G37: CASE guard for division by zero kept.

CREATE OR REPLACE FUNCTION dev_catalog.sandbox.fn_trips_by_day(p_day DATE)
RETURNS TABLE (
  tpep_pickup_datetime  TIMESTAMP,
  tpep_dropoff_datetime TIMESTAMP,
  trip_distance         DOUBLE,
  fare_amount           DOUBLE,
  pickup_zip            INT,
  dropoff_zip           INT,
  trip_minutes          INT,
  fare_per_mile         DOUBLE
)
COMMENT 'Migrated from dbo.fnTripsByDay'
RETURN
  SELECT
    t.tpep_pickup_datetime,
    t.tpep_dropoff_datetime,
    t.trip_distance,
    t.fare_amount,
    t.pickup_zip,
    t.dropoff_zip,
    dev_catalog.sandbox.fn_trip_minutes(t.tpep_pickup_datetime, t.tpep_dropoff_datetime) AS trip_minutes,
    CASE WHEN t.trip_distance > 0 THEN round(t.fare_amount / t.trip_distance, 2) END      AS fare_per_mile
  FROM dev_catalog.sandbox.trips_test AS t
  WHERE CAST(t.tpep_pickup_datetime AS DATE) = p_day;
