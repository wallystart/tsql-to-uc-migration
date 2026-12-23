-- ============================================================================
-- Source     : input/tables/columns.csv (dbo.DailyBoroughSummary, table)
-- Target     : dev_catalog.sandbox.daily_borough_summary (table)
-- Status     : REVIEW
-- Depends on : none
-- Changes    : Table for the procedure usp_load_daily_summary. Run this file first.
--              REVIEW: does not exist in UC yet. The new table is empty.
--              REVIEW: the source has a primary key on TripDate and Borough. This table does not enforce it.
--              G13: DATETIME2(0) changed to TIMESTAMP_NTZ (target.yaml).
-- ============================================================================
CREATE TABLE IF NOT EXISTS dev_catalog.sandbox.daily_borough_summary (
  trip_date  DATE          NOT NULL,
  borough    STRING        NOT NULL,
  trips      INT           NOT NULL,
  total_fare DECIMAL(12,2),
  updated_at TIMESTAMP_NTZ NOT NULL
)
COMMENT 'Migrated from dbo.DailyBoroughSummary';
