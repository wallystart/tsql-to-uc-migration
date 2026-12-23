-- Source: NycTaxi.dbo.usp_GetZipReport (input/procedures)
-- Target: dev_catalog.sandbox.usp_get_zip_report
-- Status: REVIEW
-- Depends on: dev_catalog.sandbox.trips_test, dev_catalog.sandbox.fn_zip_borough
-- Changes:
--   Read-only procedure changed to SQL table function (delivery.procedures.read_only_as table_function).
--   sp_executesql with dynamic ORDER BY changed to a static CASE in ORDER BY. No SQL injection risk.
--   lower(p_order_by) = 'fare' sorts by total_fare. Other values sort by trips. Ties sort by dropoff_zip.
--   TOP 10 changed to LIMIT 10.
--   REVIEW: callers change from EXEC to SELECT * FROM dev_catalog.sandbox.usp_get_zip_report(10001, 'trips').

CREATE OR REPLACE FUNCTION dev_catalog.sandbox.usp_get_zip_report(p_zip INT, p_order_by STRING DEFAULT 'trips')
RETURNS TABLE (
  dropoff_zip      INT,
  dropoff_borough  STRING,
  trips            INT,
  total_fare       DOUBLE
)
COMMENT 'Migrated from dbo.usp_GetZipReport (read-only procedure)'
RETURN
  SELECT g.dropoff_zip, g.dropoff_borough, g.trips, g.total_fare
  FROM (
    SELECT
      t.dropoff_zip,
      dev_catalog.sandbox.fn_zip_borough(t.dropoff_zip) AS dropoff_borough,
      CAST(count(*) AS INT)                                AS trips,
      sum(t.fare_amount)                                   AS total_fare
    FROM dev_catalog.sandbox.trips_test AS t
    WHERE t.pickup_zip = p_zip
    GROUP BY t.dropoff_zip
  ) AS g
  ORDER BY CASE WHEN lower(p_order_by) = 'fare' THEN g.total_fare ELSE g.trips END DESC,
           g.dropoff_zip
  LIMIT 10;
