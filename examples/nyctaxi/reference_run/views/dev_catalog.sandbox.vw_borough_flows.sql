-- Source: NycTaxi.dbo.vw_BoroughFlows (input/views)
-- Target: dev_catalog.sandbox.vw_borough_flows
-- Status: AUTO
-- Depends on: dev_catalog.sandbox.trips_test, dev_catalog.sandbox.fn_zip_borough
-- Changes:
--   G01: the filter on 'outside nyc' uses COLLATE UTF8_LCASE (source collation is _CI_).
--   G06: ISNULL changed to coalesce.
--   String + changed to concat. The values are not NULL (fn_zip_borough returns 'Unknown').

CREATE OR REPLACE VIEW dev_catalog.sandbox.vw_borough_flows
COMMENT 'Migrated from dbo.vw_BoroughFlows'
AS
SELECT
  b.pickup_borough,
  b.dropoff_borough,
  concat(upper(left(b.pickup_borough, 3)), '>', upper(left(b.dropoff_borough, 3))) AS route_code,
  count(*)                                                                         AS trips,
  coalesce(sum(b.fare_amount), 0)                                                  AS total_fare
FROM (
  SELECT
    dev_catalog.sandbox.fn_zip_borough(pickup_zip)  AS pickup_borough,
    dev_catalog.sandbox.fn_zip_borough(dropoff_zip) AS dropoff_borough,
    fare_amount
  FROM dev_catalog.sandbox.trips_test
) AS b
WHERE b.pickup_borough COLLATE UTF8_LCASE <> 'outside nyc'
GROUP BY b.pickup_borough, b.dropoff_borough;
