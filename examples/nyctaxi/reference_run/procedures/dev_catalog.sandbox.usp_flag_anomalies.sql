-- Source: NycTaxi.dbo.usp_FlagAnomalies (input/procedures)
-- Target: dev_catalog.sandbox.usp_flag_anomalies
-- Status: REVIEW
-- Depends on: dev_catalog.sandbox.trips_test, dev_catalog.sandbox.trip_anomaly
-- Changes:
--   RAISERROR changed to SIGNAL SQLSTATE '45000' with the same message.
--   WHILE loop kept. DATEADD(day) changed to date_add.
--   G35: @@ROWCOUNT of the INSERT changed to a count with the same filter before the INSERT.
--   G37: CASE guard for division by zero kept.
--   @MaxFarePerMile FLOAT = 50 changed to p_max_fare_per_mile DOUBLE DEFAULT 50.
--   The result set SELECT @Total AS AnomaliesFlagged is kept as SELECT v_total AS anomalies_flagged.
--   REVIEW: callers must use CALL. ODBC callers cannot use CALL.

CREATE OR REPLACE PROCEDURE dev_catalog.sandbox.usp_flag_anomalies(
    IN p_from_day          DATE,
    IN p_to_day            DATE,
    IN p_max_fare_per_mile DOUBLE DEFAULT 50
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.usp_FlagAnomalies'
AS BEGIN
  DECLARE v_day   DATE;
  DECLARE v_total INT DEFAULT 0;
  DECLARE v_rows  INT DEFAULT 0;

  IF p_from_day > p_to_day THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'FromDay must be before or equal to ToDay';
  END IF;

  SET v_day = p_from_day;
  WHILE v_day <= p_to_day DO
    DELETE FROM dev_catalog.sandbox.trip_anomaly WHERE trip_date = v_day;

    SET v_rows = (
      SELECT CAST(count(*) AS INT)
      FROM dev_catalog.sandbox.trips_test AS t
      WHERE CAST(t.tpep_pickup_datetime AS DATE) = v_day
        AND (t.tpep_dropoff_datetime < t.tpep_pickup_datetime
             OR CASE WHEN t.trip_distance > 0 THEN t.fare_amount / t.trip_distance END > p_max_fare_per_mile));

    INSERT INTO dev_catalog.sandbox.trip_anomaly (trip_date, tpep_pickup_datetime, pickup_zip, reason)
    SELECT v_day,
           t.tpep_pickup_datetime,
           t.pickup_zip,
           CASE WHEN t.tpep_dropoff_datetime < t.tpep_pickup_datetime THEN 'NEGATIVE_DURATION'
                ELSE 'HIGH_FARE_PER_MILE' END
    FROM dev_catalog.sandbox.trips_test AS t
    WHERE CAST(t.tpep_pickup_datetime AS DATE) = v_day
      AND (t.tpep_dropoff_datetime < t.tpep_pickup_datetime
           -- G37: CASE guards the division.
           OR CASE WHEN t.trip_distance > 0 THEN t.fare_amount / t.trip_distance END > p_max_fare_per_mile);

    SET v_total = v_total + v_rows;
    SET v_day = date_add(v_day, 1);
  END WHILE;

  SELECT v_total AS anomalies_flagged;
END;
