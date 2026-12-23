-- ============================================================================
-- Source     : input/procedures/dbo.usp_LoadDailySummary.sql (procedure)
-- Target     : dev_catalog.sandbox.usp_load_daily_summary (UC procedure)
-- Status     : BLOCKED-SOURCE + REVIEW
-- Depends on : todo_source.dbo.trips, dev_catalog.sandbox.daily_borough_summary,
--              dev_catalog.sandbox.fn_zip_borough
-- Changes    : #day changed to a subquery in each statement (G36).
--              UPDATE ... FROM and INSERT ... NOT EXISTS changed to one MERGE.
--              The transaction is not necessary. One MERGE on one table is atomic.
--              TRY/CATCH removed. The error goes to the caller, as in the source.
--              G01, G03: the match on borough uses rtrim and UTF8_LCASE.
--              REVIEW G01: measure the performance of the join on borough.
--              G35: @@ROWCOUNT gave the inserted rows only. The count occurs before the MERGE.
--              REVIEW G13: GETDATE() changed to localtimestamp().
--              REVIEW G35: the count and the MERGE are two statements.
-- ============================================================================
CREATE OR REPLACE PROCEDURE dev_catalog.sandbox.usp_load_daily_summary(
    IN  p_day           DATE,
    OUT p_rows_inserted INT
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.usp_LoadDailySummary'
AS BEGIN
  -- REVIEW: G35 a change to the tables between this count and the MERGE makes the count incorrect.
  SET p_rows_inserted = (
    SELECT CAST(count(*) AS INT)
    FROM (SELECT DISTINCT dev_catalog.sandbox.fn_zip_borough(t.pickup_zip) AS borough
          FROM todo_source.dbo.trips AS t
          WHERE CAST(t.tpep_pickup_datetime AS DATE) = p_day) AS d
    WHERE NOT EXISTS (
      SELECT 1 FROM dev_catalog.sandbox.daily_borough_summary AS x
      WHERE x.trip_date = p_day AND rtrim(x.borough) COLLATE UTF8_LCASE = rtrim(d.borough) COLLATE UTF8_LCASE));

  -- SOURCE-ISSUE: a borough that has no more trips for the day keeps its old row. The source does not delete it.
  MERGE INTO dev_catalog.sandbox.daily_borough_summary AS s
  USING (SELECT dev_catalog.sandbox.fn_zip_borough(t.pickup_zip) AS borough,
                CAST(count(*) AS INT)                           AS trips,
                sum(CAST(t.fare_amount AS DECIMAL(12,2)))        AS total_fare
         FROM todo_source.dbo.trips AS t
         WHERE CAST(t.tpep_pickup_datetime AS DATE) = p_day
         GROUP BY dev_catalog.sandbox.fn_zip_borough(t.pickup_zip)) AS d
    -- REVIEW: G01 measure the performance of this join
    ON s.trip_date = p_day AND rtrim(s.borough) COLLATE UTF8_LCASE = rtrim(d.borough) COLLATE UTF8_LCASE
  WHEN MATCHED THEN UPDATE SET
    s.trips     = d.trips,
    s.total_fare = d.total_fare,
    s.updated_at = localtimestamp()  -- REVIEW: G13 GETDATE() used the time zone of the server
  WHEN NOT MATCHED THEN INSERT (trip_date, borough, trips, total_fare, updated_at)
    VALUES (p_day, d.borough, d.trips, d.total_fare, localtimestamp());  -- REVIEW: G13
END;
