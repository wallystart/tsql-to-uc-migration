# Semantic differences

These differences give different results with no error. Use this list in two steps:
1. Inventory: find the risk flags in each source object.
2. Review: check each converted object.

For each item that you find, apply the rule in `config/target.yaml`. If no rule applies, add `-- REVIEW: <ID> <reason>` on the line.

The column "Tested" shows the items that `tests/local_spark_checks.py` checks on the Databricks side.

| ID | T-SQL pattern | Difference in Databricks | Fix | Tested |
|---|---|---|---|---|
| G01 | String `=`, `<>`, `IN`, `LIKE`, `JOIN`, `GROUP BY`, `DISTINCT` with a `_CI_` collation | Comparisons are case-sensitive. Joins can lose rows. `GROUP BY` can make more groups. | Use `semantics.string_case_handling`: `utf8_lcase`: `a COLLATE UTF8_LCASE = b`. `upper`: `upper(a) = upper(b)`. `binary`: keep and flag. For `GROUP BY` and `DISTINCT`, see "G01 in GROUP BY and DISTINCT" below. | yes |
| G02 | `REPLACE`, `CHARINDEX` with a `_CI_` collation | The search is case-sensitive | Same as G01. `replace(lower(s), ...)` changes the output. Flag it. | yes |
| G03 | `=` on CHAR or VARCHAR with trailing spaces | SQL Server ignores trailing spaces in `=`. Databricks does not. | If `trailing_spaces` is `rtrim`: `rtrim(a) = rtrim(b)` | yes |
| G04 | `LEN(s)` | `LEN` does not count trailing spaces | `length(rtrim(s))` | yes |
| G05 | `CONCAT(a, NULL, b)` | T-SQL ignores NULL. `concat` returns NULL. | `concat_ws('', a, b)` | yes |
| G06 | `ISNULL(a, b)` | `isnull` has one argument in Databricks. T-SQL also casts `b` to the type of `a`. | `coalesce(a, b)`. If `a` is a short VARCHAR, flag it. | yes |
| G07 | `int / int` | T-SQL gives an integer. Databricks gives a decimal or double. | `a div b`. Both cut toward zero. | yes |
| G08 | `AVG(int_col)` | T-SQL gives INT. Databricks gives DOUBLE. | Use `semantics.integer_avg`. `keep_int`: `CAST(avg(x) AS INT)` (BIGINT for a BIGINT column). It cuts toward zero, as T-SQL. If the value is `CHANGE_ME`, ask. | yes |
| G09 | `DATEDIFF(second \| minute \| hour \| month \| year \| quarter \| week, a, b)` | T-SQL counts the boundaries between the dates. `datediff(YEAR, '2025-12-31', '2026-01-01')` is 0 in Databricks and 1 in T-SQL. | Year: `year(b) - year(a)`. Month: `(year(b)*12 + month(b)) - (year(a)*12 + month(a))`. Second: `unix_seconds(b) - unix_seconds(a)`. Minute: `floor(unix_seconds(b)/60) - floor(unix_seconds(a)/60)`. Hour: the same with `3600`. The arguments must be `TIMESTAMP_NTZ`. See "G09 and daylight saving time" below. | yes |
| G10 | `DATEDIFF(day, dt1, dt2)` on DATETIME | T-SQL counts midnights. Databricks counts full days. | `datediff(DAY, CAST(dt1 AS DATE), CAST(dt2 AS DATE))` | yes |
| G11 | `DATEPART(weekday, d)`, `DATENAME(weekday, d)`, `@@DATEFIRST` | `dayofweek` always gives 1 for Sunday. The language of the source session sets the text of `DATENAME`. | If `datefirst` is 7: `dayofweek(d)`. If not: map with CASE and flag it. `DATENAME(weekday, d)`: `date_format(d, 'EEEE')`. Flag the locale. | yes |
| G12 | `DATEPART(week, d)` | `weekofyear` is ISO. T-SQL week 1 starts on January 1. | Flag it. `iso_week` to `weekofyear` is correct. | no |
| G13 | `GETDATE()`, DATETIME columns | `TIMESTAMP` uses the session time zone. `GETDATE()` gives the server local time. | `TIMESTAMP_NTZ`. `localtimestamp()` gives NTZ in the session time zone. Flag it if `source_server_timezone` is not the session time zone. | yes |
| G14 | Equality on DATETIME | DATETIME has 3.33 ms precision. Databricks has microseconds. | Flag joins on timestamps | no |
| G15 | Implicit casts: `date_col = '20260131'`, `'1' + 1` | ANSI mode is strict. `'1' + 1` is not a string concatenation. | Use explicit `CAST` or `to_date` | no |
| G16 | `CAST('' AS INT)` | T-SQL gives 0. Databricks gives an error. | `coalesce(try_cast(nullif(s, '') AS INT), 0)` only if the user confirms that 0 is correct | yes |
| G17 | `TINYINT` | 0 to 255 in T-SQL. -128 to 127 in Databricks. | `SMALLINT` | yes |
| G18 | `BIT` compared to 1 or 0 | The UC column can be BOOLEAN | Get the UC type. Use `= true` for BOOLEAN. | no |
| G19 | `SELECT @x = col FROM t` with many rows | T-SQL keeps the last row. Databricks gives an error. | Use an aggregate or `LIMIT 1` with `ORDER BY`. Flag it. | yes |
| G20 | `TOP n` with no `ORDER BY` | The rows are not the same in each engine | `LIMIT n`. Flag it. | no |
| G21 | Sort order with a collation | Binary sort puts uppercase before lowercase | Flag it if the sequence is important | no |
| G22 | `ROW_NUMBER() OVER (ORDER BY <not unique>)` | The first row can be different | Add a unique column to `ORDER BY`. Flag it. | no |
| G23 | `LIKE '[a-z]%'` | `[...]` is literal text in Databricks `LIKE` | `rlike '^[a-z]'` | yes |
| G24 | Backslash in a string literal | A backslash is an escape character | `'\\'` or `r'...'` | yes |
| G25 | `split` for `STRING_SPLIT` | `split` uses a regex. With a pipe as separator, it splits each character. | Escape the regex metacharacters: dot, pipe, plus, star, question mark | yes |
| G26 | `STRING_AGG ... WITHIN GROUP (ORDER BY ...)` | `collect_list` does not keep a sequence | Sort with `array_sort` | no |
| G27 | Empty string and NULL | The load process can change `''` to NULL | Flag `col <> ''` and `col IS NULL` filters | no |
| G28 | Divide by zero with `ANSI_WARNINGS OFF` | T-SQL can give NULL. Databricks gives an error. | `try_divide` only if NULL was the source behavior | no |
| G29 | `ROUND(x, n, 1)` | No third argument | `CAST(x * pow(10, n) AS BIGINT) / pow(10, n)`. Flag negative values. | no |
| G30 | `LOG(x, base)` | Databricks: `log(base, x)` | Swap the arguments | yes |
| G31 | `VARCHAR(n)` variable or parameter | T-SQL cuts a longer value with no error. `STRING` keeps the full value. | `left(x, n)` where the length is important. Flag it. | yes |
| G32 | Variable or parameter with the same name as a column | In a query, the column name wins. The filter compares the column with itself. | Use `p_` for parameters and `v_` for variables | yes |
| G33 | `UPDATE ... FROM` with many matching rows | T-SQL updates with one row. `MERGE` gives an error. | Make the source unique. Flag it. | no |
| G34 | `"name"` as an identifier | Double quotes make a string literal | `` `name` `` | yes |
| G35 | `@@ROWCOUNT` after many statements | It gives the rows of the last statement only | Count the rows of the correct statement | no |
| G37 | `x > 0 AND y / x > n` as a guard for division | SQL Server and Databricks do not guarantee the evaluation sequence of `AND`. The division can run on rows with `x = 0`. | Keep the `CASE WHEN x > 0 THEN y / x END` guard, or use `try_divide(y, x)` | no |
| G38 | A procedure with `ORDER BY` changed to a table function | A table function does not guarantee the sequence of the rows. SQL Server returned the rows of the procedure in sequence. | The callers must add `ORDER BY`. Flag it. | no |
| G36 | `#temp` changed to a temporary view that uses a parameter or variable | Databricks SQL rejects it at creation: LOCAL_VARIABLE_IN_TEMP_OBJECT_DEFINITION. Open-source Spark accepts it, then the view fails after the block ends. | Use a subquery or CTE in each statement. Use a temporary view only if it has no variables. | yes |

## G01 in GROUP BY and DISTINCT

1. `utf8_lcase`: group by `col COLLATE UTF8_LCASE`. Output `min(col)`.
2. `upper`: group by `upper(col)`. Output `min(col)`. Do not output `upper(col)`, because it changes the text.
3. Change `DISTINCT` to `GROUP BY` and use the same rule.
4. If another output column uses `col`, use `min(col)` in that expression too. Example: `left(min(col), 3)`. If not, the query fails with MISSING_AGGREGATION.
5. If the expression gives only constant values with one spelling, do not add a rule. Example: a function that returns `'Manhattan'` or `'Queens'`.
6. `min(col)` gives one of the original spellings. SQL Server can show a different one. Add `-- REVIEW: G01`.
7. If a join uses a collation or `upper`, add `-- REVIEW: G01 measure the performance of this join`. This kit did not measure it.

## G09 and daylight saving time

`date_trunc` changes a `TIMESTAMP_NTZ` value to `TIMESTAMP`. The session time zone then changes the result. In a session with `America/New_York`, 02:30 to 03:00 on 2026-03-08 gave -30 minutes. The correct value is 30.

1. Do not use `date_trunc` for G09.
2. If a column is `TIMESTAMP`, use `CAST(col AS TIMESTAMP_NTZ)` before the formula. Without the cast, the result is incorrect when a clock change is between the two values.
3. Day: use the formula in G10. It gives the correct result with `TIMESTAMP_NTZ`.

`tests/local_spark_checks.py` checks these formulas on open-source Spark 4.3 with the session time zone `America/New_York`. They were not run on a SQL warehouse. In Phase 4, run this query on the SQL warehouse. The result must be 30.

```sql
SET TIME ZONE 'America/New_York';
SELECT floor(unix_seconds(b)/60) - floor(unix_seconds(a)/60) AS minutes
FROM VALUES (TIMESTAMP_NTZ'2026-03-08 02:30:00', TIMESTAMP_NTZ'2026-03-08 03:00:00') AS v(a, b);
```

## Inventory search patterns

Search each source file for these patterns. The search is not case-sensitive.

```
CURSOR | FETCH NEXT | #\w+ | @\w+\s+TABLE | sp_executesql | EXEC\s*\( | BEGIN TRAN | ROLLBACK | COMMIT
TRY | CATCH | RAISERROR | THROW | OUTPUT\s+(inserted|deleted) | @@ROWCOUNT | SCOPE_IDENTITY | @@IDENTITY
UPDATE .* FROM | DELETE .* FROM .* JOIN | CROSS APPLY | OUTER APPLY | OPENQUERY | OPENROWSET | \w+\.\w+\.\w+\.\w+
DATEDIFF\s*\(\s*(second|minute|hour|month|year|quarter|week|ss|mi|hh|mm|yy|qq|wk) | DATE(PART|NAME)\s*\(\s*(weekday|dw|week|wk) | DATEFIRST
CONCAT\s*\( | ISNULL\s*\( | LEN\s*\( | TINYINT | DATETIME | LIKE\s+'[^']*\[ | INSERT .* EXEC | XML | \.nodes\( | \.value\(
```

Also flag each string comparison and each join on a string column (G01) if `source_collation` contains `_CI_`.
