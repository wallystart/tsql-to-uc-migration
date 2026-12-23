-- ============================================================================
-- Source     : input/functions/dbo.fnTripsByDay.sql (inline table-valued function)
-- Target     : dev_catalog.sandbox.fn_trips_by_day (view)
-- Status     : REVIEW
-- Depends on : dev_catalog.sandbox.fn_trips_by_day_result
-- Changes    : View on the table that fn_trips_by_day_load writes.
--              REVIEW: the view has one more column than the source, param_day. Filter on it.
-- ============================================================================
CREATE OR REPLACE VIEW dev_catalog.sandbox.fn_trips_by_day
COMMENT 'Migrated from dbo.fnTripsByDay. Run fn_trips_by_day_load first.'
AS
SELECT * EXCEPT (loaded_at) FROM dev_catalog.sandbox.fn_trips_by_day_result;
