-- ============================================================================
-- Probe of UC procedures for the pattern "table function as procedure".
-- Run on a SQL warehouse. Replace <sandbox> with <catalog>.<schema> of a sandbox.
-- Run each probe as a separate statement. Write the observed result in
-- tests/uc_procedure_probe_results.md (columns: probe, expected, observed, error class).
-- "Expected" comes from the Databricks documentation. UNKNOWN = the documentation does not say.
-- All objects start with zz_probe_. The last block drops them.
-- ============================================================================

-- ---------- Setup ----------
CREATE OR REPLACE TABLE <sandbox>.zz_probe_src AS
SELECT * FROM samples.nyctaxi.trips;

CREATE OR REPLACE TABLE <sandbox>.zz_probe_result (
  param_day  DATE,
  trips      BIGINT,
  total_fare DOUBLE,
  loaded_at  TIMESTAMP
)
CLUSTER BY (param_day);

CREATE OR REPLACE FUNCTION <sandbox>.zz_probe_tvf(p_day DATE)
RETURNS TABLE (trips BIGINT, total_fare DOUBLE)
RETURN SELECT count(*), sum(fare_amount)
       FROM <sandbox>.zz_probe_src
       WHERE CAST(tpep_pickup_datetime AS DATE) = p_day;

-- ---------- P01: base pattern with REPLACE WHERE and a variable in the predicate ----------
-- Expected: UNKNOWN (variable in REPLACE WHERE). Pass: two calls give 1 row for the day, not 2.
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_load(IN p_day DATE, OUT p_rows BIGINT)
LANGUAGE SQL
SQL SECURITY INVOKER
AS BEGIN
  INSERT INTO <sandbox>.zz_probe_result
  REPLACE WHERE param_day = p_day
  SELECT p_day, t.trips, t.total_fare, current_timestamp()
  FROM <sandbox>.zz_probe_tvf(p_day) AS t;

  SET p_rows = (SELECT count(*) FROM <sandbox>.zz_probe_result WHERE param_day = p_day);
END;

DECLARE OR REPLACE VARIABLE v_rows BIGINT;
CALL <sandbox>.zz_probe_load(DATE'2016-02-15', v_rows);
CALL <sandbox>.zz_probe_load(DATE'2016-02-15', v_rows);
SELECT v_rows AS rows_for_day;                                           -- Pass: 1
SELECT count(*) AS all_rows FROM <sandbox>.zz_probe_result;              -- Pass: 1

-- ---------- P02: string literal for a DATE parameter ----------
-- Expected: error or implicit cast (the documentation says the argument must match the type).
CALL <sandbox>.zz_probe_load('2016-02-16', v_rows);

-- ---------- P03: CALL inside a query ----------
-- Expected: syntax error.
SELECT * FROM (CALL <sandbox>.zz_probe_load(DATE'2016-02-17', v_rows));

-- ---------- P04: use the result set of a procedure in another statement ----------
-- Expected: syntax error.
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_rows(IN p_day DATE)
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  SELECT * FROM <sandbox>.zz_probe_result WHERE param_day = p_day;
END;
CALL <sandbox>.zz_probe_rows(DATE'2016-02-15');                          -- Pass: shows rows
CREATE OR REPLACE TABLE <sandbox>.zz_probe_ctas AS CALL <sandbox>.zz_probe_rows(DATE'2016-02-15');

-- ---------- P05: procedure with the same name as a function ----------
-- Expected: error (procedures and functions share one namespace in a schema).
CREATE PROCEDURE <sandbox>.zz_probe_tvf(IN p_day DATE)
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  SELECT 1;
END;

-- ---------- P06: DDL in the body ----------
-- Expected: UNKNOWN. Pass: CALL works and the table exists.
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_ddl()
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  CREATE TABLE IF NOT EXISTS <sandbox>.zz_probe_ddl_table (id INT);
  INSERT INTO <sandbox>.zz_probe_ddl_table VALUES (1);
END;
CALL <sandbox>.zz_probe_ddl();
SELECT count(*) FROM <sandbox>.zz_probe_ddl_table;                       -- Pass: 1

-- ---------- P07: EXECUTE IMMEDIATE and IDENTIFIER in the body ----------
-- Expected: UNKNOWN. Pass: returns a count.
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_dynamic(IN p_table STRING)
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  DECLARE v_count BIGINT;
  EXECUTE IMMEDIATE 'SELECT count(*) FROM IDENTIFIER(:t)' INTO v_count USING p_table AS t;
  SELECT v_count AS rows_in_table;
END;
CALL <sandbox>.zz_probe_dynamic('<sandbox>.zz_probe_result');

-- ---------- P08: nested CALL ----------
-- Expected: works (the documentation allows 64 levels).
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_outer(IN p_day DATE)
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  DECLARE v_inner BIGINT;
  CALL <sandbox>.zz_probe_load(p_day, v_inner);
  SELECT v_inner AS rows_for_day;
END;
CALL <sandbox>.zz_probe_outer(DATE'2016-02-18');                         -- Pass: 1

-- ---------- P09: temporary view with a parameter (G36) ----------
-- Expected: UNKNOWN in the body. After the CALL, the view can fail.
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_temp(IN p_day DATE)
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  CREATE OR REPLACE TEMPORARY VIEW zz_probe_tv AS
    SELECT * FROM <sandbox>.zz_probe_result WHERE param_day = p_day;
  SELECT count(*) AS rows_in_body FROM zz_probe_tv;
END;
CALL <sandbox>.zz_probe_temp(DATE'2016-02-15');                          -- Pass: 1
SELECT count(*) FROM zz_probe_tv;                                        -- Record: error or count

-- ---------- P10: a procedure reads a table function ----------
-- P01 already does this. Record P01 as the result.

-- ---------- P11: NULL parameter with <=> in REPLACE WHERE ----------
-- Expected: UNKNOWN. Pass: two calls with NULL give 1 row with param_day NULL.
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_null(IN p_day DATE)
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  INSERT INTO <sandbox>.zz_probe_result
  REPLACE WHERE param_day <=> p_day
  SELECT p_day, 0, 0, current_timestamp();
END;
CALL <sandbox>.zz_probe_null(NULL);
CALL <sandbox>.zz_probe_null(NULL);
SELECT count(*) FROM <sandbox>.zz_probe_result WHERE param_day IS NULL;  -- Pass: 1

-- ---------- P12: the body is checked only at CALL ----------
-- Expected: CREATE works, CALL fails (documentation).
CREATE OR REPLACE PROCEDURE <sandbox>.zz_probe_broken()
LANGUAGE SQL SQL SECURITY INVOKER
AS BEGIN
  SELECT * FROM <sandbox>.zz_probe_table_that_does_not_exist;
END;
CALL <sandbox>.zz_probe_broken();

-- ---------- P13: two calls at the same time (manual) ----------
-- Make a job with two SQL tasks with no dependency between them. Run both at the same time:
--   CALL <sandbox>.zz_probe_load(DATE'2016-02-20', v_rows);   (task 1, declare v_rows first)
--   CALL <sandbox>.zz_probe_load(DATE'2016-02-21', v_rows);   (task 2)
-- Record: both succeed, or one fails with a concurrent write error.

-- ---------- P14: NULL parameter with = in REPLACE WHERE, and the OUT value after an error ----------
-- Expected: error. The inserted row has param_day NULL, and NULL = NULL is not true.
-- After the error, the OUT value stays unchanged (documentation).
SET VARIABLE v_rows = -1;
CALL <sandbox>.zz_probe_load(CAST(NULL AS DATE), v_rows);
SELECT v_rows;                                                           -- Record the value

-- ---------- Cleanup ----------
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_load;
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_rows;
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_ddl;
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_dynamic;
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_outer;
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_temp;
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_null;
DROP PROCEDURE IF EXISTS <sandbox>.zz_probe_broken;
DROP FUNCTION  IF EXISTS <sandbox>.zz_probe_tvf;
DROP TABLE     IF EXISTS <sandbox>.zz_probe_ctas;
DROP TABLE     IF EXISTS <sandbox>.zz_probe_ddl_table;
DROP TABLE     IF EXISTS <sandbox>.zz_probe_result;
DROP TABLE     IF EXISTS <sandbox>.zz_probe_src;
DROP VIEW      IF EXISTS zz_probe_tv;
