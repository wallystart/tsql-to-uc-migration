# Data types, functions and syntax

Legend:
- OK: direct conversion.
- CHECK: the conversion can change results. Apply the rule in `config/target.yaml` or add `-- REVIEW`. The ID (G01...) refers to `semantic-gotchas.md`.
- REWRITE: there is no equivalent. Change the logic.

## Data types

| T-SQL | Databricks | |
|---|---|---|
| `BIGINT`, `INT`, `SMALLINT` | same | OK |
| `TINYINT` | `SMALLINT` | CHECK G17. SQL Server range is 0 to 255. Databricks `TINYINT` is -128 to 127. |
| `BIT` | `BOOLEAN` | CHECK G18. Use the type of the UC column. |
| `DECIMAL(p,s)`, `NUMERIC(p,s)` | `DECIMAL(p,s)` | OK |
| `MONEY`, `SMALLMONEY` | `DECIMAL(19,4)`, `DECIMAL(10,4)` | OK |
| `FLOAT`, `REAL` | `DOUBLE`, `FLOAT` | OK |
| `CHAR`, `VARCHAR`, `NCHAR`, `NVARCHAR`, `TEXT`, `NTEXT` | `STRING` | CHECK G03, G31 |
| `DATE` | `DATE` | OK |
| `DATETIME`, `DATETIME2`, `SMALLDATETIME` | value of `semantics.datetime_type` | CHECK G13 |
| `DATETIMEOFFSET` | `TIMESTAMP` | CHECK. The offset is lost. The value changes to UTC. |
| `TIME` | `STRING` | CHECK. There is no TIME type. |
| `UNIQUEIDENTIFIER` | `STRING` | OK |
| `BINARY`, `VARBINARY`, `IMAGE` | `BINARY` | OK |
| `XML` | `STRING` and `xpath_*` functions | REWRITE, usually MANUAL |
| `SQL_VARIANT` | `VARIANT` | CHECK |
| `HIERARCHYID`, `GEOGRAPHY`, `GEOMETRY` | none | MANUAL |

## Identifiers and literals

| T-SQL | Databricks | |
|---|---|---|
| `[My Column]` | `my_column`, or `` `My Column` `` | OK |
| `"name"` (identifier) | `` `name` `` | CHECK G34. Double quotes make a string literal. |
| `N'text'` | `'text'` | OK |
| `'C:\path'` | `'C:\\path'` or `r'C:\path'` | CHECK G24. A backslash is an escape character. |
| `@var` | `v_var` (`DECLARE`) | CHECK G32 |
| `db.schema.table`, `schema.table` | `catalog.schema.table` | Use the mapping |
| `server.db.schema.table` | none | BLOCKED, or use a federation mapping |

## NULL and conditions

| T-SQL | Databricks | |
|---|---|---|
| `ISNULL(a, b)` | `coalesce(a, b)` | CHECK G06. `isnull(x)` in Databricks has one argument and returns BOOLEAN. |
| `COALESCE`, `NULLIF` | same | OK |
| `IIF(c, a, b)` | `if(c, a, b)` or `CASE` | OK |
| `CHOOSE(i, a, b)` | `elt(i, a, b)` | OK |

## Strings

| T-SQL | Databricks | |
|---|---|---|
| `a + b` | `a \|\| b` | OK. NULL gives NULL in both. |
| `CONCAT(a, b, ...)` | `concat_ws('', a, b, ...)` | CHECK G05 |
| `LEN(s)` | `length(rtrim(s))` | CHECK G04 |
| `DATALENGTH(s)` | `octet_length(s)` | CHECK. `NVARCHAR` uses 2 bytes for each character in SQL Server. |
| `CHARINDEX(sub, s [, start])` | `locate(sub, s [, start])` | OK |
| `PATINDEX('%pat%', s)` | `regexp_instr(s, <regex>)` | CHECK. Change the pattern to a regex. |
| `SUBSTRING`, `LEFT`, `RIGHT`, `LTRIM`, `RTRIM`, `TRIM`, `UPPER`, `LOWER`, `REVERSE`, `TRANSLATE` | same | OK |
| `REPLACE(s, a, b)` | `replace(s, a, b)` | CHECK G02 |
| `REPLICATE(s, n)` | `repeat(s, n)` | OK |
| `RIGHT(REPLICATE('0', n) + s, n)` | `lpad(s, n, '0')` | CHECK. Different when `s` is longer than `n`. |
| `SPACE(n)` | `space(n)` | OK |
| `STUFF(s, pos, len, rep)` | `overlay(s PLACING rep FROM pos FOR len)` | OK |
| `STRING_SPLIT(s, ',')` | `explode(split(s, ','))` | CHECK G25 |
| `STRING_AGG(x, ',') WITHIN GROUP (ORDER BY y)` | `array_join(transform(array_sort(collect_list(struct(y, x))), e -> e.x), ',')` | CHECK G26 |
| `FORMAT(n, 'N2')` | `format_number(n, 2)` | CHECK |
| `QUOTENAME(s)` | `IDENTIFIER()` in dynamic SQL | CHECK |

## Dates

| T-SQL | Databricks | |
|---|---|---|
| `GETDATE()`, `SYSDATETIME()`, `CURRENT_TIMESTAMP` | `localtimestamp()` (gives `TIMESTAMP_NTZ`) or `current_timestamp()` | CHECK G13 |
| `GETUTCDATE()` | `to_utc_timestamp(current_timestamp(), current_timezone())` | OK |
| `CAST(GETDATE() AS DATE)` | `current_date()` | CHECK G13 |
| `DATEADD(unit, n, d)` | `dateadd(UNIT, n, d)` | OK |
| `d + 1` (DATETIME) | `dateadd(DAY, 1, d)` | REWRITE. `timestamp + int` gives an error. |
| `DATEDIFF(unit, a, b)` | see G09 and G10 | CHECK |
| `DATEPART(year, d)` and the same for month, day, hour | `year(d)`, `month(d)`, `day(d)`, `hour(d)` | OK |
| `DATEPART(weekday, d)` | `dayofweek(d)` (1 = Sunday) | CHECK G11 |
| `DATEPART(week, d)` | none | CHECK G12 |
| `DATEPART(iso_week, d)` | `weekofyear(d)` | OK |
| `DATENAME(weekday, d)` | `date_format(d, 'EEEE')` | CHECK G11. Add `-- REVIEW: G11` for the locale. |
| `DATENAME(month, d)` | `date_format(d, 'MMMM')` | CHECK. Add `-- REVIEW` for the locale. |
| `EOMONTH(d [, n])` | `last_day(d)`, `last_day(add_months(d, n))` | OK |
| `DATEFROMPARTS(y, m, d)` | `make_date(y, m, d)` | OK |
| `DATETIMEFROMPARTS(...)` | `make_timestamp_ntz(...)` | OK |
| `ISDATE(s)` | `try_to_timestamp(s) IS NOT NULL` | CHECK. The accepted formats are different. |

### CONVERT style codes

| `CONVERT(varchar, d, N)` | Databricks |
|---|---|
| 23, 120, 121 | `date_format(d, 'yyyy-MM-dd')`, `'yyyy-MM-dd HH:mm:ss'`, `'yyyy-MM-dd HH:mm:ss.SSS'` |
| 112 | `date_format(d, 'yyyyMMdd')` |
| 101, 103, 104, 105 | `'MM/dd/yyyy'`, `'dd/MM/yyyy'`, `'dd.MM.yyyy'`, `'dd-MM-yyyy'` |
| 108 | `'HH:mm:ss'` |
| `CONVERT(date, '20250131', 112)` | `to_date('20250131', 'yyyyMMdd')` |
| `CONVERT(type, x)` with no style | `CAST(x AS type)` |

## Numbers and conversions

| T-SQL | Databricks | |
|---|---|---|
| `int / int` | `a div b` | CHECK G07 |
| `%` | `%` | OK |
| `CEILING`, `FLOOR`, `ABS`, `POWER`, `SQRT`, `SIGN`, `EXP` | `ceil`, `floor`, `abs`, `power`, `sqrt`, `sign`, `exp` | OK |
| `LOG(x, base)` | `log(base, x)` | CHECK G30 |
| `SQUARE(x)` | `power(x, 2)` | OK |
| `ROUND(x, n)` | `round(x, n)` | OK. Both round half away from zero. |
| `ROUND(x, n, 1)` | see G29 | CHECK |
| `TRY_CAST`, `TRY_CONVERT` | `try_cast` | OK |
| `ISNUMERIC(s)` | `try_cast(s AS DECIMAL(38,10)) IS NOT NULL` | CHECK. `ISNUMERIC` accepts `$`, `,`, `+` and `e`. |
| `NEWID()` | `uuid()` | OK |
| `AVG(int_col)` | see G08 | CHECK |
| `STDEV`, `STDEVP`, `VAR`, `VARP` | `stddev_samp`, `stddev_pop`, `var_samp`, `var_pop` | OK |
| `COUNT_BIG` | `count` | OK |

## System functions

| T-SQL | Databricks |
|---|---|
| `SUSER_SNAME()`, `SYSTEM_USER`, `USER_NAME()` | `current_user()` |
| `DB_NAME()` | `current_catalog()` |
| `@@SERVERNAME`, `HOST_NAME()`, `APP_NAME()` | none. Remove, or use a constant with `-- REVIEW` |
| `OBJECT_ID('x') IS NOT NULL` | `IF NOT EXISTS` clauses, or `information_schema` |
| `@@ROWCOUNT`, `SCOPE_IDENTITY()`, `@@IDENTITY`, `@@ERROR`, `@@TRANCOUNT` | see `objects-and-procedural.md` |

## Query syntax

| T-SQL | Databricks | |
|---|---|---|
| `SELECT TOP n` | `LIMIT n` | CHECK G20 |
| `TOP n WITH TIES` | `QUALIFY rank() OVER (ORDER BY ...) <= n` | OK |
| `TOP n PERCENT` | window function with `percent_rank` | CHECK |
| `OFFSET m ROWS FETCH NEXT n ROWS ONLY` | `LIMIT n OFFSET m` | OK |
| `SELECT ... INTO new_table` | `CREATE TABLE ... AS SELECT` | OK |
| `CROSS APPLY (subquery)` | `JOIN LATERAL (subquery)` | CHECK. A correlated subquery with `TOP` is not supported. Use `ROW_NUMBER()`. |
| `OUTER APPLY (subquery)` | `LEFT JOIN LATERAL (subquery) ON true` | CHECK. Same as above. |
| `PIVOT (... FOR c IN ([a], [b]))` | `PIVOT (... FOR c IN ('a', 'b'))` | OK |
| `UNPIVOT` | `UNPIVOT` | OK |
| CTE, window functions, `GROUPING SETS`, `ROLLUP`, `CUBE` | same | OK |
| Recursive CTE | `WITH RECURSIVE` | OK. Add `MAX RECURSION LEVEL n` if the depth is more than 100. |
| `LIKE '[A-C]%'` | `rlike '^[A-C]'` | CHECK G23 |
| `EXCEPT`, `INTERSECT`, `UNION [ALL]` | same | OK |
