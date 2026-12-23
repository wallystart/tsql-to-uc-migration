-- ============================================================================
-- Source     : input/views/dbo.vw_LongTrips.sql (view)
-- Target     : dev_catalog.sandbox.vw_long_trips (view)
-- Status     : BLOCKED-SOURCE
-- Depends on : todo_source.dbo.trips, dev_catalog.sandbox.fn_trip_minutes
-- Changes    : Removed TOP 100 PERCENT and ORDER BY.
--              G05: CONCAT changed to concat_ws('', ...). NULL gives no text, as in the source.
--              CONVERT style 112 changed to date_format 'yyyyMMdd'.
-- ============================================================================
CREATE OR REPLACE VIEW dev_catalog.sandbox.vw_long_trips
COMMENT 'Migrated from dbo.vw_LongTrips'
AS
SELECT
  t.tpep_pickup_datetime                                                       AS tpep_pickup_datetime,
  t.tpep_dropoff_datetime                                                      AS tpep_dropoff_datetime,
  dev_catalog.sandbox.fn_trip_minutes(t.tpep_pickup_datetime, t.tpep_dropoff_datetime) AS trip_minutes,
  concat_ws('', CAST(t.pickup_zip AS STRING), '-', CAST(t.dropoff_zip AS STRING))    AS zip_pair,
  t.trip_distance                                                             AS trip_distance,
  t.fare_amount                                                               AS fare_amount,
  CASE WHEN date_format(t.tpep_pickup_datetime, 'yyyyMMdd')
            <> date_format(t.tpep_dropoff_datetime, 'yyyyMMdd')
       THEN 1 ELSE 0 END                                                     AS crosses_midnight
FROM todo_source.dbo.trips AS t
WHERE dev_catalog.sandbox.fn_trip_minutes(t.tpep_pickup_datetime, t.tpep_dropoff_datetime) >= 60;
-- SOURCE-ISSUE: the source has ORDER BY in a view. SQL Server does not guarantee this sequence. A reader must sort.
