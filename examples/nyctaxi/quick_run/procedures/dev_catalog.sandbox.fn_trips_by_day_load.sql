-- ============================================================================
-- Source     : input/functions/dbo.fnTripsByDay.sql (inline table-valued function)
-- Target     : dev_catalog.sandbox.fn_trips_by_day_load (UC procedure)
-- Status     : BLOCKED-SOURCE + REVIEW
-- Depends on : todo_source.dbo.trips, dev_catalog.sandbox.fn_trips_by_day_result,
--              dev_catalog.sandbox.fn_trip_minutes
-- Changes    : Table function changed to a procedure that writes a table (table_functions_as).
--              A second call with the same day replaces the rows.
--              REVIEW: the callers change. Call the procedure, then read the view fn_trips_by_day.
--              REVIEW: the table has the data of the last call for each day.
--              REVIEW: two calls at the same time are not tested (probe P13).
-- Usage      : CALL dev_catalog.sandbox.fn_trips_by_day_load(DATE'2016-02-15', v_rows);
--              SELECT * FROM dev_catalog.sandbox.fn_trips_by_day WHERE param_day = DATE'2016-02-15';
-- ============================================================================
CREATE OR REPLACE PROCEDURE dev_catalog.sandbox.fn_trips_by_day_load(
    IN  p_day  DATE,
    OUT p_rows BIGINT
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.fnTripsByDay (table-valued function)'
AS BEGIN
  INSERT INTO dev_catalog.sandbox.fn_trips_by_day_result
  REPLACE WHERE param_day <=> p_day
  SELECT
    p_day,
    t.tpep_pickup_datetime,
    t.tpep_dropoff_datetime,
    t.trip_distance,
    t.fare_amount,
    t.pickup_zip,
    t.dropoff_zip,
    dev_catalog.sandbox.fn_trip_minutes(t.tpep_pickup_datetime, t.tpep_dropoff_datetime),
    CASE WHEN t.trip_distance > 0 THEN round(t.fare_amount / t.trip_distance, 2) END,
    current_timestamp()
  FROM todo_source.dbo.trips AS t
  WHERE CAST(t.tpep_pickup_datetime AS DATE) = p_day;

  SET p_rows = (SELECT count(*) FROM dev_catalog.sandbox.fn_trips_by_day_result WHERE param_day <=> p_day);
END;
