-- ============================================================================
-- Source     : input/views/dbo.vw_BoroughFlows.sql (view)
-- Target     : dev_catalog.sandbox.vw_borough_flows (view)
-- Status     : BLOCKED-SOURCE
-- Depends on : todo_source.dbo.trips, dev_catalog.sandbox.fn_zip_borough
-- Changes    : G01, G03: the filter uses rtrim and UTF8_LCASE.
--              G01: GROUP BY has no collation. The function gives constant values with one spelling.
--              G06: ISNULL changed to coalesce.
-- ============================================================================
CREATE OR REPLACE VIEW dev_catalog.sandbox.vw_borough_flows
COMMENT 'Migrated from dbo.vw_BoroughFlows'
AS
SELECT
  dev_catalog.sandbox.fn_zip_borough(t.pickup_zip)                            AS pickup_borough,
  dev_catalog.sandbox.fn_zip_borough(t.dropoff_zip)                           AS dropoff_borough,
  -- SOURCE-ISSUE: Bronx and Brooklyn have the same code, BRO. RouteCode does not identify one route.
  upper(left(dev_catalog.sandbox.fn_zip_borough(t.pickup_zip), 3)) || '>' ||
    upper(left(dev_catalog.sandbox.fn_zip_borough(t.dropoff_zip), 3))         AS route_code,
  count(*)                                                                   AS trips,
  coalesce(sum(t.fare_amount), 0)                                             AS total_fare
FROM todo_source.dbo.trips AS t
WHERE rtrim(dev_catalog.sandbox.fn_zip_borough(t.pickup_zip)) COLLATE UTF8_LCASE <> 'outside nyc'
GROUP BY
  dev_catalog.sandbox.fn_zip_borough(t.pickup_zip),
  dev_catalog.sandbox.fn_zip_borough(t.dropoff_zip);
