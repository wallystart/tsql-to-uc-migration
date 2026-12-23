-- ============================================================================
-- Source     : input/tables/columns.csv (dbo.TripAnomaly, table)
-- Target     : dev_catalog.sandbox.trip_anomaly (table)
-- Status     : REVIEW
-- Depends on : none
-- Changes    : Table for the procedure usp_flag_anomalies. Run this file first.
--              REVIEW: does not exist in UC yet. The new table is empty.
--              G13: DATETIME2(0) changed to TIMESTAMP_NTZ (target.yaml).
-- ============================================================================
CREATE TABLE IF NOT EXISTS dev_catalog.sandbox.trip_anomaly (
  trip_date            DATE          NOT NULL,
  tpep_pickup_datetime TIMESTAMP_NTZ NOT NULL,
  pickup_zip           INT,
  reason               STRING        NOT NULL
)
COMMENT 'Migrated from dbo.TripAnomaly';
