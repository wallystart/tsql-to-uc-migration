-- ============================================================================
-- Run on the SQL warehouse. Replace <sandbox> with config/target.yaml sandbox_schema.
-- 1. Upload data/trips.csv to the volume /Volumes/<catalog>/<schema>/<volume>/nyctaxi/.
-- 2. Upload expected_results/*.csv to /Volumes/.../nyctaxi/expected_results/.
-- 3. Run this script.
-- The table has the same columns and types as samples.nyctaxi.trips.
-- The session time zone must be UTC. The CSV has UTC timestamps.
-- ============================================================================
SET TIME ZONE 'UTC';

CREATE OR REPLACE TABLE <sandbox>.trips_test AS
SELECT
  to_timestamp(tpep_pickup_datetime,  'yyyy-MM-dd HH:mm:ss') AS tpep_pickup_datetime,
  to_timestamp(tpep_dropoff_datetime, 'yyyy-MM-dd HH:mm:ss') AS tpep_dropoff_datetime,
  CAST(trip_distance AS DOUBLE) AS trip_distance,
  CAST(fare_amount   AS DOUBLE) AS fare_amount,
  CAST(pickup_zip    AS INT)    AS pickup_zip,
  CAST(dropoff_zip   AS INT)    AS dropoff_zip
FROM read_files('/Volumes/<catalog>/<schema>/<volume>/nyctaxi/trips.csv',
                format => 'csv', header => true, schema =>
                'tpep_pickup_datetime STRING, tpep_dropoff_datetime STRING, trip_distance STRING, fare_amount STRING, pickup_zip STRING, dropoff_zip STRING');

-- Check: must be 1012 rows.
SELECT count(*) AS rows_loaded FROM <sandbox>.trips_test;

-- Check: the column types agree with the real table.
DESCRIBE TABLE samples.nyctaxi.trips;
DESCRIBE TABLE <sandbox>.trips_test;
