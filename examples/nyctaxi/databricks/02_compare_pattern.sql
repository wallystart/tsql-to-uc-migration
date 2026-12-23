-- ============================================================================
-- Pattern to compare a converted object with the SQL Server result.
-- Run after the conversion. Use one block for each case in expected_results/manifest.md.
-- Replace <sandbox>, the volume path and the target statement.
-- Empty results in both queries = equal.
-- EXCEPT ALL also finds a different number of duplicate rows. EXCEPT does not.
-- ============================================================================
SET TIME ZONE 'UTC';

-- Example: case vw_borough_flows
CREATE OR REPLACE TEMPORARY VIEW expected AS
SELECT * FROM read_files('/Volumes/<catalog>/<schema>/<volume>/nyctaxi/expected_results/vw_borough_flows.csv',
                         format => 'csv', header => true);

CREATE OR REPLACE TEMPORARY VIEW actual AS
SELECT
  CAST(pickup_borough  AS STRING)              AS PickupBorough,
  CAST(dropoff_borough AS STRING)              AS DropoffBorough,
  CAST(route_code      AS STRING)              AS RouteCode,
  CAST(trips           AS STRING)              AS Trips,
  CAST(round(total_fare, 6) AS STRING)         AS TotalFare     -- FLOAT sums: compare with rounding
FROM <sandbox>.vw_borough_flows;

-- Rows in SQL Server, not in Databricks
SELECT PickupBorough, DropoffBorough, RouteCode, Trips, CAST(round(CAST(TotalFare AS DOUBLE), 6) AS STRING) AS TotalFare
FROM expected
EXCEPT ALL
SELECT * FROM actual;

-- Rows in Databricks, not in SQL Server
SELECT * FROM actual
EXCEPT ALL
SELECT PickupBorough, DropoffBorough, RouteCode, Trips, CAST(round(CAST(TotalFare AS DOUBLE), 6) AS STRING)
FROM expected;

-- Rules for the other cases:
-- 1. Read the CSV with header => true. All columns are STRING. Cast both sides to STRING.
-- 2. Round FLOAT and DOUBLE values to 6 decimals on both sides.
-- 3. Format timestamps as 'yyyy-MM-dd HH:mm:ss' on the Databricks side.
-- 4. An empty CSV value is NULL. Compare with coalesce(x, '') on both sides if necessary.
-- 5. For procedures: run the same calls as the manifest (same days, same order), then compare.
