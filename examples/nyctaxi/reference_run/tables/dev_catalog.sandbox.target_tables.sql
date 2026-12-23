-- Source: NycTaxi.dbo.DailyBoroughSummary, NycTaxi.dbo.TripAnomaly (examples/nyctaxi/source/setup/00_schema.sql)
-- Target: dev_catalog.sandbox.daily_borough_summary, dev_catalog.sandbox.trip_anomaly
-- Status: AUTO
-- Depends on: none
-- Changes:
--   User decision: the tables do not exist in UC. Created in the sandbox schema with the types of 00_schema.sql.
--   DATETIME2(0) changed to TIMESTAMP. PRIMARY KEY is informational in UC.

CREATE OR REPLACE TABLE dev_catalog.sandbox.daily_borough_summary (
  trip_date   DATE          NOT NULL,
  borough     VARCHAR(20)   NOT NULL,
  trips       INT           NOT NULL,
  total_fare  DECIMAL(12,2),
  updated_at  TIMESTAMP     NOT NULL,
  CONSTRAINT pk_daily_borough_summary PRIMARY KEY (trip_date, borough)
) COMMENT 'Migrated from dbo.DailyBoroughSummary';

CREATE OR REPLACE TABLE dev_catalog.sandbox.trip_anomaly (
  trip_date             DATE        NOT NULL,
  tpep_pickup_datetime  TIMESTAMP   NOT NULL,
  pickup_zip            INT,
  reason                VARCHAR(30) NOT NULL
) COMMENT 'Migrated from dbo.TripAnomaly';
