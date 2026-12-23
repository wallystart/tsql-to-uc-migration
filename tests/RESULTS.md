# Local test results

Command: `python3 tests/local_spark_checks.py`

Engine: open-source Apache Spark (local mode). Session time zone: UTC. The G09 checks for a clock change use America/New_York.

The SQL Server values in the tests come from the T-SQL rules. A SQL Server run did not produce them.

Spark 4.3.0. Checks: 68. Passed: 68. Failed: 0.

| Part | ID | Check | Result | Detail |
|---|---|---|---|---|
| A | G01 | String = is case-sensitive | PASS |  |
| A | G01 | COLLATE UTF8_LCASE compares without case | PASS |  |
| A | G01 | GROUP BY with utf8_lcase and min(col) keeps an original spelling | PASS | [('Ab', 2), ('X', 1)] |
| A | G01 | GROUP BY with upper and min(col) keeps an original spelling | PASS | [('Ab', 2), ('X', 1)] |
| A | G01 | GROUP BY upper(col) with another expression on col is an error | PASS |  |
| A | G01 | GROUP BY upper(col) with min(col) in the other expression works | PASS |  |
| A | G02 | replace() is case-sensitive | PASS |  |
| A | G03 | = does not ignore trailing spaces | PASS |  |
| A | G03 | rtrim() on both sides gives the T-SQL result | PASS |  |
| A | G04 | length() counts trailing spaces | PASS |  |
| A | G04 | length(rtrim()) gives the T-SQL LEN result | PASS |  |
| A | G05 | concat() with NULL gives NULL | PASS |  |
| A | G05 | concat_ws('', ...) gives the T-SQL CONCAT result | PASS |  |
| A | G06 | isnull(a, b) is an error (one argument only) | PASS | WRONG_NUM_ARGS.WITHOUT_SUGGESTION |
| A | G07 | int / int gives a decimal value | PASS |  |
| A | G07 | div gives the T-SQL integer result | PASS |  |
| A | G07 | div cuts toward zero, as T-SQL | PASS |  |
| A | G08 | avg(int) gives DOUBLE | PASS |  |
| A | G09 | datediff(YEAR) counts full years (T-SQL gives 1) | PASS |  |
| A | G09 | Year boundary formula gives the T-SQL result | PASS |  |
| A | G09 | Month boundary formula gives the T-SQL result | PASS |  |
| A | G09 | SECOND epoch formula on TIMESTAMP_NTZ, clock change in New York | PASS | [1800, 3601, 14401, -31] |
| A | G09 | MINUTE epoch formula on TIMESTAMP_NTZ, clock change in New York | PASS | [30, 61, 241, -1] |
| A | G09 | HOUR epoch formula on TIMESTAMP_NTZ, clock change in New York | PASS | [1, 2, 5, -1] |
| A | G09 | DAY formula (G10) on TIMESTAMP_NTZ, clock change in New York | PASS | [0, 0, 1, 0] |
| A | G09 | date_trunc gives an incorrect result on the clock change (T-SQL gives 30) | PASS | got=-30 |
| A | G09 | TIMESTAMP with no cast to NTZ gives an incorrect result (T-SQL gives 61) | PASS | got=1 |
| A | G10 | datediff(DAY) on timestamps counts full days (T-SQL gives 1) | PASS |  |
| A | G10 | datediff(DAY) on dates gives the T-SQL result | PASS |  |
| A | G11 | dayofweek() gives 1 for Sunday | PASS |  |
| A | G11 | date_format 'EEEE' gives the weekday name | PASS |  |
| A | G13 | localtimestamp() gives TIMESTAMP_NTZ | PASS |  |
| A | G13 | timestamp + 1 is an error | PASS |  |
| A | G16 | CAST('' AS INT) is an error (T-SQL gives 0) | PASS |  |
| A | G17 | TINYINT cannot hold 200 | PASS |  |
| A | G19 | Scalar subquery with many rows is an error | PASS |  |
| A | G23 | LIKE '[a-c]%' is literal text | PASS |  |
| A | G23 | rlike '^[a-c]' gives the T-SQL result | PASS |  |
| A | G24 | Backslash is an escape character | PASS |  |
| A | G25 | split(s, '|') splits each character | PASS |  |
| A | G25 | Escaped pipe gives the correct split | PASS |  |
| A | G30 | log(base, x) argument order | PASS |  |
| A | G31 | STRING keeps the full value (VARCHAR(3) cuts it) | PASS |  |
| A | G34 | Double quotes make a string literal | PASS |  |
| A | G32 | Variable with a column name: the column wins (filter has no effect) | PASS | rows=2, expected 1 if the variable won |
| A | G32 | Variable with prefix v_ filters correctly | PASS | rows=1 |
| A | G36 | Temporary view with a variable fails after the block ends | PASS | UNRESOLVED_COLUMN.WITH_SUGGESTION |
| A | DISC | Normalize OrderLines | PASS | order_lines |
| A | DISC | Normalize tbl_Customer | PASS | customer |
| A | DISC | Normalize vw_OrderSummary | PASS | order_summary |
| A | DISC | Normalize SalesTransaction | PASS | sales_transaction |
| A | DISC | levenshtein('orders', 'order') is 1 | PASS |  |
| B | DEPLOY | Create the example function | PASS |  |
| B | DEPLOY | Create the example view | PASS |  |
| B | VIEW | Same order IDs as SQL Server | PASS | [1, 2, 5] |
| B | VIEW | Order 1: all columns equal SQL Server | PASS | got=('WEB-00000001', 'First1  Last1', 100.0, 3, 1, 'Active') |
| B | VIEW | Order 2: all columns equal SQL Server | PASS | got=('GEN-00000002', 'First2 Middle2 Last2', 0.0, 3, 2, 'Inactive') |
| B | VIEW | Order 5: all columns equal SQL Server | PASS | got=('GEN-00000005', 'First1  Last1', 20.0, -3, 10, 'Active') |
| B | FUNC | fn_format_order_number(NULL, 7) = GEN-00000007 | PASS | GEN-00000007 |
| B | FUNC | fn_format_order_number('ab', 42) = AB-00000042 | PASS | AB-00000042 |
| B | FUNC | fn_format_order_number('   ', 1) = GEN-00000001 | PASS | GEN-00000001 |
| B | FUNC | fn_format_order_number('abcd', 1) = ABC-00000001 | PASS | ABC-00000001 |
| B | FUNC | fn_format_order_number('x', -5) = X-000000-5 | PASS | X-000000-5 |
| B | NAIVE | A naive join loses rows (proof for G01 and G03) | PASS | naive rows=2, SQL Server rows=3 |
| C | PARSE | MERGE statement parses | PASS |  |
| C | RUN | p_rows_loaded = 1 (same as @@ROWCOUNT in SQL Server) | PASS | got=1 |
| C | RUN | One alert for order 2 (same as the cursor) | PASS | [2] |
| C | MERGE | MERGE updates order 1 (15) and inserts order 2 (-3) | PASS | [(1, 15.0, True), (2, -3.0, False)] |

## Not tested here

- `CREATE PROCEDURE` and `CALL`. Open-source Spark does not have them. Test them on a SQL warehouse (Phase 4).
- `MERGE` execution. Open-source Spark does not run MERGE on file tables. The test parses the MERGE and checks its match logic with a SELECT.
- T-SQL syntax of the examples: sqlglot parses the view and the procedure. sqlglot cannot parse IF ... ELSE in a function body. The IF statement of the function parses when it is alone.
- Query 4 of `tools/extract_definitions.sql`. sqlglot parses it. It was not run on SQL Server.
- The G09 epoch formulas on a SQL warehouse. See the query in `semantic-gotchas.md`.
