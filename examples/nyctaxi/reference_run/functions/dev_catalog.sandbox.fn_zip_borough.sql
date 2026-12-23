-- Source: NycTaxi.dbo.fnZipBorough (input/functions)
-- Target: dev_catalog.sandbox.fn_zip_borough
-- Status: AUTO
-- Depends on: none
-- Changes:
--   IF / ELSE IF chain changed to one CASE. The WHEN clauses keep the source sequence (Brooklyn before Queens).
--   VARCHAR(20) return changed to STRING.
--   @Zip changed to p_zip.

CREATE OR REPLACE FUNCTION dev_catalog.sandbox.fn_zip_borough(p_zip INT)
RETURNS STRING
COMMENT 'Migrated from dbo.fnZipBorough'
RETURN CASE
  WHEN p_zip IS NULL                  THEN 'Unknown'
  WHEN p_zip BETWEEN 10001 AND 10282  THEN 'Manhattan'
  WHEN p_zip BETWEEN 10301 AND 10314  THEN 'Staten Island'
  WHEN p_zip BETWEEN 10451 AND 10475  THEN 'Bronx'
  WHEN p_zip BETWEEN 11201 AND 11256  THEN 'Brooklyn'
  WHEN p_zip BETWEEN 11004 AND 11697  THEN 'Queens'
  ELSE 'Outside NYC'
END;
