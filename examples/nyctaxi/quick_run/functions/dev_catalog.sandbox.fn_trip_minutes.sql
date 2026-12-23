-- ============================================================================
-- Source     : input/functions/dbo.fnTripMinutes.sql (scalar UDF)
-- Target     : dev_catalog.sandbox.fn_trip_minutes (SQL UDF)
-- Status     : AUTO
-- Depends on : none
-- Changes    : G09: DATEDIFF(MINUTE) counts minute boundaries. The epoch formula keeps this behavior.
--              G13: DATETIME2(0) changed to TIMESTAMP_NTZ (target.yaml).
--              G32: the parameters have the prefix p_.
-- ============================================================================
CREATE OR REPLACE FUNCTION dev_catalog.sandbox.fn_trip_minutes(p_start TIMESTAMP_NTZ, p_end TIMESTAMP_NTZ)
RETURNS INT
COMMENT 'Migrated from dbo.fnTripMinutes'
RETURN CAST(floor(unix_seconds(p_end) / 60) - floor(unix_seconds(p_start) / 60) AS INT);
