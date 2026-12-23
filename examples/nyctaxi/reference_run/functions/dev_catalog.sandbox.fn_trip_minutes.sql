-- Source: NycTaxi.dbo.fnTripMinutes (input/functions)
-- Target: dev_catalog.sandbox.fn_trip_minutes
-- Status: AUTO
-- Depends on: none
-- Changes:
--   G09: DATEDIFF(MINUTE) counts minute boundaries. Both values are truncated to the minute before timestampdiff.
--   DATETIME2 parameters changed to TIMESTAMP. Session time zone is UTC.

CREATE OR REPLACE FUNCTION dev_catalog.sandbox.fn_trip_minutes(p_start TIMESTAMP, p_end TIMESTAMP)
RETURNS INT
COMMENT 'Migrated from dbo.fnTripMinutes'
RETURN CAST(timestampdiff(MINUTE, date_trunc('MINUTE', p_start), date_trunc('MINUTE', p_end)) AS INT);
