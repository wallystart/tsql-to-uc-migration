-- ============================================================================
-- Source     : input/procedures/dbo.usp_FlagAnomalies.sql (procedure)
-- Target     : dev_catalog.sandbox.usp_flag_anomalies (UC procedure)
-- Status     : BLOCKED-SOURCE + REVIEW
-- Depends on : todo_source.dbo.trips, dev_catalog.sandbox.trip_anomaly
-- Changes    : RAISERROR and RETURN changed to SIGNAL.
--              DELETE and INSERT for one day changed to one INSERT ... REPLACE WHERE.
--              The WHILE loop stays. A NULL date gives no loop and a total of 0, as in the source.
--              G35: the count after each day replaces @@ROWCOUNT.
--              G37: the CASE guard for the division stays.
--              REVIEW: a failure in the loop keeps the days that are complete, as in the source.
-- ============================================================================
CREATE OR REPLACE PROCEDURE dev_catalog.sandbox.usp_flag_anomalies(
    IN p_from_day          DATE,
    IN p_to_day            DATE,
    IN p_max_fare_per_mile DOUBLE DEFAULT 50
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.usp_FlagAnomalies'
AS BEGIN
  DECLARE v_day   DATE DEFAULT p_from_day;
  DECLARE v_total INT  DEFAULT 0;

  IF p_from_day > p_to_day THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'FromDay must be before or equal to ToDay';
  END IF;

  WHILE v_day <= p_to_day DO
    INSERT INTO dev_catalog.sandbox.trip_anomaly (trip_date, tpep_pickup_datetime, pickup_zip, reason)
    REPLACE WHERE trip_date = v_day
    SELECT
      v_day,
      t.tpep_pickup_datetime,
      t.pickup_zip,
      -- SOURCE-ISSUE: a trip with the two problems gets only the reason NEGATIVE_DURATION.
      CASE WHEN t.tpep_dropoff_datetime < t.tpep_pickup_datetime THEN 'NEGATIVE_DURATION'
           ELSE 'HIGH_FARE_PER_MILE' END
    FROM todo_source.dbo.trips AS t
    WHERE CAST(t.tpep_pickup_datetime AS DATE) = v_day
      AND (t.tpep_dropoff_datetime < t.tpep_pickup_datetime
           -- CASE guards the division (G37).
           OR CASE WHEN t.trip_distance > 0 THEN t.fare_amount / t.trip_distance END > p_max_fare_per_mile);

    SET v_total = v_total + (SELECT CAST(count(*) AS INT) FROM dev_catalog.sandbox.trip_anomaly WHERE trip_date = v_day);
    SET v_day = dateadd(DAY, 1, v_day);
  END WHILE;

  SELECT v_total AS anomalies_flagged;
END;
