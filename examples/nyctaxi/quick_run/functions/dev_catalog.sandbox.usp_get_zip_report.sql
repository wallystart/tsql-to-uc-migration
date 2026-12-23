-- ============================================================================
-- Source     : input/procedures/dbo.usp_GetZipReport.sql (read-only procedure)
-- Target     : dev_catalog.sandbox.usp_get_zip_report (SQL table function)
-- Status     : BLOCKED-SOURCE + REVIEW
-- Depends on : todo_source.dbo.trips, dev_catalog.sandbox.fn_zip_borough
-- Changes    : Read-only procedure changed to a table function (procedures.read_only_as).
--              Dynamic SQL removed. A CASE in ORDER BY replaces the list of permitted columns.
--              G01, G03: the test on p_order_by uses rtrim and UTF8_LCASE.
--              REVIEW G31: p_order_by has no length limit. The source cut the value to 20 characters.
--              REVIEW G38: a caller must add ORDER BY. A table function does not guarantee the row sequence.
--              REVIEW: the callers change from EXEC to SELECT * FROM.
-- ============================================================================
CREATE OR REPLACE FUNCTION dev_catalog.sandbox.usp_get_zip_report(
  p_zip      INT,
  p_order_by STRING DEFAULT 'trips'  -- REVIEW: G31 the source type is VARCHAR(20)
)
RETURNS TABLE (dropoff_zip INT, dropoff_borough STRING, trips INT, total_fare DOUBLE)
COMMENT 'Migrated from dbo.usp_GetZipReport'
RETURN
  SELECT r.dropoff_zip, r.dropoff_borough, r.trips, r.total_fare
  FROM (
    SELECT
      t.dropoff_zip                                      AS dropoff_zip,
      dev_catalog.sandbox.fn_zip_borough(t.dropoff_zip)  AS dropoff_borough,
      CAST(count(*) AS INT)                             AS trips,
      sum(t.fare_amount)                                 AS total_fare
    FROM todo_source.dbo.trips AS t
    WHERE t.pickup_zip = p_zip
    GROUP BY t.dropoff_zip
  ) AS r
  -- SOURCE-ISSUE: an unknown value of OrderBy gives no error. The report uses the sequence by trips.
  -- REVIEW: G38 this ORDER BY selects the 10 rows. The caller must sort the result.
  ORDER BY CASE WHEN rtrim(p_order_by) COLLATE UTF8_LCASE = 'fare' THEN r.total_fare ELSE r.trips END DESC,
           r.dropoff_zip
  LIMIT 10;
