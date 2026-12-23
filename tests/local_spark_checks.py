"""
Local checks for the migration kit. Runs on open-source Apache Spark 4.x (pip install pyspark).

Part A: checks the Databricks-side behavior of each semantic difference (G-IDs).
Part B: runs the expected outputs of the examples (function and view) on sample data.
        It compares the result with the values that SQL Server gives for the same data.
Part C: checks the example procedure. Open-source Spark does not have CREATE PROCEDURE
        and does not run MERGE on file tables. The test parses the MERGE, runs the other
        statements as a SQL script, and checks the MERGE match logic with a SELECT.

The SQL Server values in this file come from the T-SQL rules, not from a SQL Server run.
Run on a SQL warehouse (Phase 4 of AGENTS.md) for the final validation.

Usage: python3 tests/local_spark_checks.py
"""
import re
import shutil
import sys
from pathlib import Path

from pyspark.sql import SparkSession

ROOT = Path(__file__).resolve().parents[1]
EXPECTED = ROOT / "examples" / "expected_output"
WAREHOUSE = "/tmp/tsql_kit_wh"

shutil.rmtree(WAREHOUSE, ignore_errors=True)
spark = (SparkSession.builder.master("local[2]")
         .config("spark.ui.enabled", "false")
         .config("spark.sql.warehouse.dir", WAREHOUSE)
         .config("spark.sql.session.timeZone", "UTC")
         .getOrCreate())
spark.sparkContext.setLogLevel("OFF")

results = []


def record(part, check_id, description, ok, detail=""):
    results.append((part, check_id, description, "PASS" if ok else "FAIL", detail))


def value(sql):
    return spark.sql(sql).collect()[0][0]


def error_class(sql):
    try:
        spark.sql(sql).collect()
        return None
    except Exception as exc:  # noqa: BLE001
        match = re.search(r"\[([A-Z_.]+)\]", str(exc))
        return match.group(1) if match else type(exc).__name__


def local_names(sql):
    """Change the UC catalog of the examples to the local catalog."""
    return sql.replace("dev_catalog.", "spark_catalog.")


# ---------------------------------------------------------------------------
# Part A. Databricks-side behavior of each semantic difference
# ---------------------------------------------------------------------------
A = "A"
record(A, "G01", "String = is case-sensitive", value("SELECT 'abc' = 'ABC'") is False)
record(A, "G01", "COLLATE UTF8_LCASE compares without case",
       value("SELECT 'abc' COLLATE UTF8_LCASE = 'ABC'") is True)
GROUPS = "FROM VALUES ('Ab'), ('aB'), ('X') AS v(c) GROUP BY {} ORDER BY 1"
for rule, key in [("utf8_lcase", "c COLLATE UTF8_LCASE"), ("upper", "upper(c)")]:
    grouped = [tuple(r) for r in spark.sql("SELECT min(c), count(*) " + GROUPS.format(key)).collect()]
    record(A, "G01", f"GROUP BY with {rule} and min(col) keeps an original spelling",
           grouped == [("Ab", 2), ("X", 1)], str(grouped))
record(A, "G01", "GROUP BY upper(col) with another expression on col is an error",
       error_class("SELECT left(c, 1), count(*) " + GROUPS.format("upper(c)")) == "MISSING_AGGREGATION")
record(A, "G01", "GROUP BY upper(col) with min(col) in the other expression works",
       [tuple(r) for r in spark.sql("SELECT left(min(c), 1), count(*) " + GROUPS.format("upper(c)")).collect()]
       == [("A", 2), ("X", 1)])
record(A, "G02", "replace() is case-sensitive", value("SELECT replace('ABC', 'b', 'x')") == "ABC")
record(A, "G03", "= does not ignore trailing spaces", value("SELECT 'A' = 'A  '") is False)
record(A, "G03", "rtrim() on both sides gives the T-SQL result",
       value("SELECT rtrim('A') = rtrim('A  ')") is True)
record(A, "G04", "length() counts trailing spaces", value("SELECT length('ab  ')") == 4)
record(A, "G04", "length(rtrim()) gives the T-SQL LEN result", value("SELECT length(rtrim('ab  '))") == 2)
record(A, "G05", "concat() with NULL gives NULL", value("SELECT concat('a', NULL, 'b')") is None)
record(A, "G05", "concat_ws('', ...) gives the T-SQL CONCAT result",
       value("SELECT concat_ws('', 'a', NULL, 'b')") == "ab")
record(A, "G06", "isnull(a, b) is an error (one argument only)",
       error_class("SELECT isnull(NULL, 1)") is not None, error_class("SELECT isnull(NULL, 1)") or "")
record(A, "G07", "int / int gives a decimal value", value("SELECT 7 / 2") == 3.5)
record(A, "G07", "div gives the T-SQL integer result", value("SELECT 7 div 2") == 3)
record(A, "G07", "div cuts toward zero, as T-SQL", value("SELECT -7 div 2") == -3)
record(A, "G08", "avg(int) gives DOUBLE", value("SELECT typeof(avg(c)) FROM VALUES (1), (2) AS v(c)") == "double")
record(A, "G09", "datediff(YEAR) counts full years (T-SQL gives 1)",
       value("SELECT datediff(YEAR, DATE'2025-12-31', DATE'2026-01-01')") == 0)
record(A, "G09", "Year boundary formula gives the T-SQL result",
       value("SELECT year(DATE'2026-01-01') - year(DATE'2025-12-31')") == 1)
record(A, "G09", "Month boundary formula gives the T-SQL result",
       value("SELECT (year(DATE'2026-01-01')*12 + month(DATE'2026-01-01')) - "
             "(year(DATE'2025-12-31')*12 + month(DATE'2025-12-31'))") == 1)

# G09 on a day with a clock change. New York goes from 02:00 to 03:00 on 2026-03-08.
# Each value comes from a file scan. Spark then uses the session time zone of the query.
spark.sql("CREATE DATABASE IF NOT EXISTS g09")
spark.sql("CREATE TABLE g09.t (id INT, a TIMESTAMP_NTZ, b TIMESTAMP_NTZ) USING parquet")
spark.sql("""INSERT INTO g09.t VALUES
  (1, TIMESTAMP_NTZ'2026-03-08 02:30:00', TIMESTAMP_NTZ'2026-03-08 03:00:00'),
  (2, TIMESTAMP_NTZ'2026-03-08 01:59:59', TIMESTAMP_NTZ'2026-03-08 03:00:00'),
  (3, TIMESTAMP_NTZ'2026-03-07 23:59:59', TIMESTAMP_NTZ'2026-03-08 04:00:00'),
  (4, TIMESTAMP_NTZ'2026-03-08 12:00:30', TIMESTAMP_NTZ'2026-03-08 11:59:59')""")
EPOCH = "floor(unix_seconds({b})/{n}) - floor(unix_seconds({a})/{n})"
NTZ_CASES = [
    ("SECOND epoch formula", "unix_seconds(b) - unix_seconds(a)", [1800, 3601, 14401, -31]),
    ("MINUTE epoch formula", EPOCH.format(a="a", b="b", n=60), [30, 61, 241, -1]),
    ("HOUR epoch formula", EPOCH.format(a="a", b="b", n=3600), [1, 2, 5, -1]),
    ("DAY formula (G10)", "datediff(DAY, CAST(a AS DATE), CAST(b AS DATE))", [0, 0, 1, 0]),
]


def g09(expr):
    return [r[0] for r in spark.sql(f"SELECT {expr} FROM g09.t ORDER BY id").collect()]


spark.conf.set("spark.sql.session.timeZone", "America/New_York")
for label, expr, expected in NTZ_CASES:
    got = g09(expr)
    record(A, "G09", f"{label} on TIMESTAMP_NTZ, clock change in New York", got == expected, str(got))
truncated = g09("datediff(MINUTE, date_trunc('MINUTE', a), date_trunc('MINUTE', b))")
record(A, "G09", "date_trunc gives an incorrect result on the clock change (T-SQL gives 30)",
       truncated[0] == -30, f"got={truncated[0]}")
as_timestamp = g09(EPOCH.format(a="CAST(a AS TIMESTAMP)", b="CAST(b AS TIMESTAMP)", n=60))
record(A, "G09", "TIMESTAMP with no cast to NTZ gives an incorrect result (T-SQL gives 61)",
       as_timestamp[1] == 1, f"got={as_timestamp[1]}")
spark.conf.set("spark.sql.session.timeZone", "UTC")

record(A, "G10", "datediff(DAY) on timestamps counts full days (T-SQL gives 1)",
       value("SELECT datediff(DAY, TIMESTAMP_NTZ'2026-01-01 23:00', TIMESTAMP_NTZ'2026-01-02 01:00')") == 0)
record(A, "G10", "datediff(DAY) on dates gives the T-SQL result",
       value("SELECT datediff(DAY, CAST(TIMESTAMP_NTZ'2026-01-01 23:00' AS DATE), "
             "CAST(TIMESTAMP_NTZ'2026-01-02 01:00' AS DATE))") == 1)
record(A, "G11", "dayofweek() gives 1 for Sunday", value("SELECT dayofweek(DATE'2026-12-20')") == 1)
record(A, "G11", "date_format 'EEEE' gives the weekday name", value("SELECT date_format(DATE'2026-12-20', 'EEEE')") == "Sunday")
record(A, "G13", "localtimestamp() gives TIMESTAMP_NTZ", value("SELECT typeof(localtimestamp())") == "timestamp_ntz")
record(A, "G13", "timestamp + 1 is an error", error_class("SELECT TIMESTAMP_NTZ'2026-01-01 00:00' + 1") is not None)
record(A, "G16", "CAST('' AS INT) is an error (T-SQL gives 0)", error_class("SELECT CAST('' AS INT)") is not None)
record(A, "G17", "TINYINT cannot hold 200", error_class("SELECT CAST(200 AS TINYINT)") is not None)
record(A, "G19", "Scalar subquery with many rows is an error",
       error_class("SELECT (SELECT c FROM VALUES (1), (2) AS v(c))") is not None)
record(A, "G23", "LIKE '[a-c]%' is literal text", value("SELECT 'abc' LIKE '[a-c]%'") is False)
record(A, "G23", "rlike '^[a-c]' gives the T-SQL result", value("SELECT 'abc' rlike '^[a-c]'") is True)
record(A, "G24", "Backslash is an escape character", value(r"SELECT length('a\tb')") == 3)
record(A, "G25", "split(s, '|') splits each character",
       value("SELECT size(split('a|b', '|'))") == 4)
record(A, "G25", "Escaped pipe gives the correct split",
       value("SELECT size(split('a|b', '\\\\|'))") == 2)
record(A, "G30", "log(base, x) argument order", value("SELECT log(10, 100)") == 2.0)
record(A, "G31", "STRING keeps the full value (VARCHAR(3) cuts it)", value("SELECT length(CAST('ABCD' AS STRING))") == 4)
record(A, "G34", "Double quotes make a string literal", value('SELECT "order_id"') == "order_id")

spark.sql("CREATE DATABASE IF NOT EXISTS g32")
spark.sql("CREATE TABLE g32.t (d DATE) USING parquet")
spark.sql("INSERT INTO g32.t VALUES (DATE'2026-01-01'), (DATE'2026-01-02')")
same_name = value("BEGIN DECLARE d DATE DEFAULT DATE'2026-01-01'; "
                  "SELECT count(*) FROM g32.t AS t WHERE t.d = d; END")
prefixed = value("BEGIN DECLARE v_d DATE DEFAULT DATE'2026-01-01'; "
                 "SELECT count(*) FROM g32.t AS t WHERE t.d = v_d; END")
record(A, "G32", "Variable with a column name: the column wins (filter has no effect)", same_name == 2,
       f"rows={same_name}, expected 1 if the variable won")
record(A, "G32", "Variable with prefix v_ filters correctly", prefixed == 1, f"rows={prefixed}")

spark.sql(
    "BEGIN DECLARE v_d DATE DEFAULT DATE'2026-01-01'; "
    "CREATE OR REPLACE TEMPORARY VIEW g36 AS SELECT * FROM g32.t AS t WHERE t.d = v_d; "
    "SELECT count(*) FROM g36; END").collect()
g36_err = error_class("SELECT count(*) FROM g36")
record(A, "G36", "Temporary view with a variable fails after the block ends", g36_err is not None, g36_err or "")

# Discovery: name normalization in tools/uc_discovery.sql
NORM = ("lower(regexp_replace(regexp_replace('{n}', '^(tbl|vw|v|fn|udf|usp|sp)_', ''), "
        "'([a-z0-9])([A-Z])', '$1_$2'))")
for raw, expected in [("OrderLines", "order_lines"), ("tbl_Customer", "customer"),
                      ("vw_OrderSummary", "order_summary"), ("SalesTransaction", "sales_transaction")]:
    got = value("SELECT " + NORM.format(n=raw))
    record(A, "DISC", f"Normalize {raw}", got == expected, got)
record(A, "DISC", "levenshtein('orders', 'order') is 1", value("SELECT levenshtein('orders', 'order')") == 1)

# ---------------------------------------------------------------------------
# Part B. Example function and view on sample data
# ---------------------------------------------------------------------------
B = "B"
spark.sql("CREATE DATABASE IF NOT EXISTS bronze")
spark.sql("CREATE DATABASE IF NOT EXISTS sales")
spark.sql("""CREATE TABLE bronze.customer (customer_code STRING, first_name STRING,
             middle_name STRING, last_name STRING) USING parquet""")
spark.sql("""INSERT INTO bronze.customer VALUES
             ('C001', 'First1', NULL, 'Last1'),
             ('c002 ', 'First2', 'Middle2', 'Last2')""")
spark.sql("""CREATE TABLE bronze.orders (order_id INT, channel_code STRING, customer_code STRING,
             total_amount DECIMAL(19,4), total_units INT, installments INT, order_date DATE,
             delivery_date DATE, status STRING, external_ref STRING) USING parquet""")
spark.sql("""INSERT INTO bronze.orders VALUES
  (1, 'web', 'C001', 100.00, 7, 2, DATE'2025-12-31', DATE'2026-01-01', 'A',  'X1'),
  (2, NULL,  'C002', NULL,   10, 3, DATE'2026-01-15', DATE'2026-03-01', 'i',  'R2  '),
  (3, 'ret', 'C001', 5.00,   1, 1, DATE'2026-02-01', DATE'2026-02-02', 'a',  '   '),
  (5, '  ',  'c001', 20.00, -7, 2, DATE'2026-03-10', DATE'2027-01-05', 'a ', 'Z')""")

# SQL Server result for the same data (T-SQL rules, collation _CI_AS):
#  - order 3: LEN('   ') = 0, so the WHERE removes it.
#  - order 2: 'C002' = 'c002 ' is true (case and trailing spaces ignored).
#  - order 5: 'c001' = 'C001' is true. LEN('  ') = 0, so prefix GEN. -7 / 2 = -3. 'a ' = 'a' is true.
#  - CONCAT ignores NULL: 'First1' + ' ' + ' ' + 'Last1' = 'First1  Last1'.
#  - DATEDIFF(month) counts month boundaries: 2025-12-31 to 2026-01-01 = 1.
TSQL_EXPECTED = {
    1: ("WEB-00000001", "First1  Last1", 100.0, 3, 1, "Active"),
    2: ("GEN-00000002", "First2 Middle2 Last2", 0.0, 3, 2, "Inactive"),
    5: ("GEN-00000005", "First1  Last1", 20.0, -3, 10, "Active"),
}

fn_sql = local_names((EXPECTED / "functions" / "dev_catalog.sales.fn_format_order_number.sql").read_text())
view_sql = local_names((EXPECTED / "views" / "dev_catalog.sales.vw_order_summary.sql").read_text())
for label, sql in [("function", fn_sql), ("view", view_sql)]:
    err = error_class(sql)
    record(B, "DEPLOY", f"Create the example {label}", err is None, err or "")

rows = spark.sql("SELECT * FROM spark_catalog.sales.vw_order_summary ORDER BY order_id").collect()
got = {r.order_id: (r.order_number, r.customer_name, float(r.total_amount), r.units_per_installment,
                    r.months_to_deliver, r.status_desc) for r in rows}
record(B, "VIEW", "Same order IDs as SQL Server", sorted(got) == sorted(TSQL_EXPECTED), str(sorted(got)))
for oid, exp in TSQL_EXPECTED.items():
    record(B, "VIEW", f"Order {oid}: all columns equal SQL Server", got.get(oid) == exp, f"got={got.get(oid)}")

fn_cases = [("NULL", 7, "GEN-00000007"), ("'ab'", 42, "AB-00000042"), ("'   '", 1, "GEN-00000001"),
            ("'abcd'", 1, "ABC-00000001"), ("'x'", -5, "X-000000-5")]
for code, oid, exp in fn_cases:
    res = value(f"SELECT spark_catalog.sales.fn_format_order_number({code}, {oid})")
    record(B, "FUNC", f"fn_format_order_number({code}, {oid}) = {exp}", res == exp, res)

# Naive conversion: shows why the review step is necessary.
naive = value("""SELECT count(*) FROM bronze.orders o JOIN bronze.customer c
                 ON c.customer_code = o.customer_code WHERE length(o.external_ref) > 0""")
record(B, "NAIVE", "A naive join loses rows (proof for G01 and G03)", naive < len(TSQL_EXPECTED),
       f"naive rows={naive}, SQL Server rows={len(TSQL_EXPECTED)}")

# ---------------------------------------------------------------------------
# Part C. Example procedure
# ---------------------------------------------------------------------------
C = "C"
spark.sql("""CREATE TABLE bronze.sales_transaction (order_id INT, amount DECIMAL(19,4),
             transaction_date TIMESTAMP_NTZ) USING parquet""")
spark.sql("""INSERT INTO bronze.sales_transaction VALUES
  (1, 10, TIMESTAMP_NTZ'2026-12-01 08:00'), (1, 5, TIMESTAMP_NTZ'2026-12-01 20:00'),
  (2, -3, TIMESTAMP_NTZ'2026-12-01 09:00'), (3, 7, TIMESTAMP_NTZ'2026-12-02 01:00')""")
spark.sql("""CREATE TABLE sales.daily_sales (order_id INT, load_date DATE, amount DECIMAL(19,4),
             updated_at TIMESTAMP_NTZ) USING parquet""")
spark.sql("INSERT INTO sales.daily_sales VALUES (1, DATE'2026-12-01', 99, TIMESTAMP_NTZ'2026-12-01 00:00')")
spark.sql("CREATE TABLE sales.sales_alert (order_id INT, load_date DATE, reason STRING) USING parquet")

proc_sql = local_names((EXPECTED / "procedures" / "dev_catalog.sales.usp_load_daily_sales.sql").read_text())
body = proc_sql[proc_sql.index("AS BEGIN") + len("AS "):].rstrip().rstrip(";")
merge_match = re.search(r"MERGE INTO.*?;", body, re.S)
merge_sql = merge_match.group(0).rstrip(";")

parser = spark._jsparkSession.sessionState().sqlParser()
try:
    parser.parsePlan(merge_sql.replace("p_load_date", "DATE'2026-12-01'"))
    record(C, "PARSE", "MERGE statement parses", True)
except Exception as exc:  # noqa: BLE001
    record(C, "PARSE", "MERGE statement parses", False, str(exc)[:120])

script = body.replace(merge_match.group(0), "")
script = script.replace(
    "BEGIN", "BEGIN\n  DECLARE p_load_date DATE DEFAULT DATE'2026-12-01';\n  DECLARE p_rows_loaded BIGINT;", 1)
script = script[: script.rstrip().rfind("END")] + "  SELECT p_rows_loaded;\nEND"
rows_loaded = value(script)
# SQL Server: @@ROWCOUNT after the INSERT = 1 (order 2 is new, order 1 exists).
record(C, "RUN", "p_rows_loaded = 1 (same as @@ROWCOUNT in SQL Server)", rows_loaded == 1, f"got={rows_loaded}")
alerts = [r.order_id for r in spark.sql("SELECT order_id FROM sales.sales_alert").collect()]
record(C, "RUN", "One alert for order 2 (same as the cursor)", alerts == [2], str(alerts))

match_rows = spark.sql("""
  SELECT s.order_id, CAST(s.amount AS DOUBLE) AS amount, t.order_id IS NOT NULL AS matched
  FROM (SELECT order_id, sum(amount) AS amount FROM bronze.sales_transaction
        WHERE CAST(transaction_date AS DATE) = DATE'2026-12-01' GROUP BY order_id) AS s
  LEFT JOIN sales.daily_sales AS t
    ON t.order_id = s.order_id AND t.load_date = DATE'2026-12-01'
  ORDER BY s.order_id""").collect()
got_match = [(r.order_id, r.amount, r.matched) for r in match_rows]
# SQL Server: UPDATE changes order 1 to 15. INSERT adds order 2 with -3. Order 3 is another day.
record(C, "MERGE", "MERGE updates order 1 (15) and inserts order 2 (-3)",
       got_match == [(1, 15.0, True), (2, -3.0, False)], str(got_match))

# ---------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------
failed = [r for r in results if r[3] == "FAIL"]
print(f"Spark {spark.version}. Checks: {len(results)}. Passed: {len(results) - len(failed)}. Failed: {len(failed)}.")
print()
print("| Part | ID | Check | Result | Detail |")
print("|---|---|---|---|---|")
for part, cid, desc, res, detail in results:
    print(f"| {part} | {cid} | {desc} | {res} | {detail} |")
spark.stop()
sys.exit(1 if failed else 0)
