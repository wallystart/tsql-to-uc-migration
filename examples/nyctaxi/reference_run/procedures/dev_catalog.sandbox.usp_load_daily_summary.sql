-- Source: NycTaxi.dbo.usp_LoadDailySummary (input/procedures)
-- Target: dev_catalog.sandbox.usp_load_daily_summary
-- Status: REVIEW
-- Depends on: dev_catalog.sandbox.trips_test, dev_catalog.sandbox.daily_borough_summary, dev_catalog.sandbox.fn_zip_borough
-- Changes:
--   G36: #day temp table changed to a subquery in MERGE USING.
--   UPDATE ... FROM and INSERT ... WHERE NOT EXISTS changed to one MERGE.
--   G35: @@ROWCOUNT of the INSERT changed to a count of new keys before the MERGE.
--   G13: GETDATE() changed to current_timestamp() (UTC session).
--   BEGIN TRAN / TRY / CATCH removed. One MERGE is atomic. An error stops the call.
--   Borough key compare uses rtrim and UTF8_LCASE (trailing_spaces rtrim, string_case_handling utf8_lcase).
--   REVIEW: callers must use CALL with an OUT variable. ODBC callers cannot use CALL.

CREATE OR REPLACE PROCEDURE dev_catalog.sandbox.usp_load_daily_summary(
    IN  p_day           DATE,
    OUT p_rows_inserted INT
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.usp_LoadDailySummary'
AS BEGIN
  SET p_rows_inserted = (
    SELECT CAST(count(*) AS INT)
    FROM (SELECT dev_catalog.sandbox.fn_zip_borough(pickup_zip) AS borough
          FROM dev_catalog.sandbox.trips_test
          WHERE CAST(tpep_pickup_datetime AS DATE) = p_day
          GROUP BY dev_catalog.sandbox.fn_zip_borough(pickup_zip)) AS d
    WHERE NOT EXISTS (
      SELECT 1 FROM dev_catalog.sandbox.daily_borough_summary AS x
      WHERE x.trip_date = p_day
        AND rtrim(x.borough) COLLATE UTF8_LCASE = rtrim(d.borough) COLLATE UTF8_LCASE));

  MERGE INTO dev_catalog.sandbox.daily_borough_summary AS s
  USING (SELECT dev_catalog.sandbox.fn_zip_borough(pickup_zip)          AS borough,
                CAST(count(*) AS INT)                                      AS trips,
                CAST(sum(CAST(fare_amount AS DECIMAL(12,2))) AS DECIMAL(12,2)) AS total_fare
         FROM dev_catalog.sandbox.trips_test
         WHERE CAST(tpep_pickup_datetime AS DATE) = p_day
         GROUP BY dev_catalog.sandbox.fn_zip_borough(pickup_zip)) AS d
    ON s.trip_date = p_day
   AND rtrim(s.borough) COLLATE UTF8_LCASE = rtrim(d.borough) COLLATE UTF8_LCASE
  WHEN MATCHED THEN UPDATE SET
    s.trips      = d.trips,
    s.total_fare = d.total_fare,
    s.updated_at = current_timestamp()
  WHEN NOT MATCHED THEN INSERT (trip_date, borough, trips, total_fare, updated_at)
    VALUES (p_day, d.borough, d.trips, d.total_fare, current_timestamp());
END;
