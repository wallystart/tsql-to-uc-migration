-- ============================================================================
-- Source     : input/functions/dbo.fnTripsByDay.sql (inline table-valued function)
-- Target     : dev_catalog.sandbox.fn_trips_by_day_result (table)
-- Status     : REVIEW
-- Depends on : none
-- Changes    : Table for the procedure fn_trips_by_day_load. Run this file first.
--              REVIEW: does not exist in UC yet. The new table is empty.
--              The column types come from input/tables/columns.csv.
--              G13: DATETIME2(0) changed to TIMESTAMP_NTZ (target.yaml).
-- ============================================================================
CREATE TABLE IF NOT EXISTS dev_catalog.sandbox.fn_trips_by_day_result (
  param_day             DATE,
  tpep_pickup_datetime  TIMESTAMP_NTZ,
  tpep_dropoff_datetime TIMESTAMP_NTZ,
  trip_distance         DOUBLE,
  fare_amount           DOUBLE,
  pickup_zip            INT,
  dropoff_zip           INT,
  trip_minutes          INT,
  fare_per_mile         DOUBLE,
  loaded_at             TIMESTAMP
)
CLUSTER BY (param_day);
