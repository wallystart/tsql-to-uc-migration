-- Source: NycTaxi.dbo.vw_LongTrips (input/views)
-- Target: dev_catalog.sandbox.vw_long_trips
-- Status: AUTO
-- Depends on: dev_catalog.sandbox.trips_test, dev_catalog.sandbox.fn_trip_minutes
-- Changes:
--   TOP 100 PERCENT and ORDER BY removed. A view has no guaranteed order. Callers must use ORDER BY.
--   G05: CONCAT with NULL changed to concat_ws('', ...). NULL becomes an empty string, as in SQL Server.
--   CONVERT(char(8), ..., 112) changed to date_format(..., 'yyyyMMdd').

CREATE OR REPLACE VIEW dev_catalog.sandbox.vw_long_trips
COMMENT 'Migrated from dbo.vw_LongTrips'
AS
SELECT
  tpep_pickup_datetime,
  tpep_dropoff_datetime,
  dev_catalog.sandbox.fn_trip_minutes(tpep_pickup_datetime, tpep_dropoff_datetime) AS trip_minutes,
  concat_ws('', CAST(pickup_zip AS STRING), '-', CAST(dropoff_zip AS STRING))         AS zip_pair,
  trip_distance,
  fare_amount,
  CASE WHEN date_format(tpep_pickup_datetime, 'yyyyMMdd')
            <> date_format(tpep_dropoff_datetime, 'yyyyMMdd')
       THEN 1 ELSE 0 END                                                              AS crosses_midnight
FROM dev_catalog.sandbox.trips_test
WHERE dev_catalog.sandbox.fn_trip_minutes(tpep_pickup_datetime, tpep_dropoff_datetime) >= 60;
