# Objects and procedural code

The examples use fully qualified names. Use the names from the mapping.

## Views

Source:
```sql
CREATE VIEW dbo.vw_OpenOrders WITH SCHEMABINDING AS
SELECT TOP 100 PERCENT o.OrderId, ISNULL(o.TotalAmount, 0) AS TotalAmount
FROM dbo.Orders o WITH (NOLOCK)
WHERE o.Status = 'O'
ORDER BY o.OrderId;
```
Target:
```sql
CREATE OR REPLACE VIEW dev_catalog.sales.vw_open_orders
COMMENT 'Migrated from dbo.vw_OpenOrders'
AS
SELECT o.order_id, coalesce(o.total_amount, 0) AS total_amount
FROM dev_catalog.bronze.orders AS o
WHERE o.status COLLATE UTF8_LCASE = 'O';  -- G01: source collation is case-insensitive
```
- Remove `TOP 100 PERCENT` and `ORDER BY`. SQL Server does not keep this order either.
- Use the UC column names from the mapping.
- A UC view runs with the privileges of the view owner. A reader needs only `SELECT` on the view.

Materialized view (only if `delivery.views.materialized` lists it):
```sql
CREATE OR REPLACE MATERIALIZED VIEW dev_catalog.sales.mv_x SCHEDULE EVERY 1 DAY AS SELECT ...;
```

## Scalar functions

If the function is one expression, convert it directly:
```sql
CREATE OR REPLACE FUNCTION dev_catalog.sales.fn_net_amount(gross DECIMAL(19,4), tax_rate DECIMAL(5,4))
RETURNS DECIMAL(19,4)
RETURN gross / (1 + tax_rate);
```

If the function has variables and IF statements, change them to one CASE expression:
```sql
-- Source body
DECLARE @r VARCHAR(10);
IF @amount >= 100000 SET @r = 'HIGH'
ELSE IF @amount >= 10000 SET @r = 'MEDIUM'
ELSE SET @r = 'LOW';
RETURN @r;
```
```sql
-- Target
RETURN CASE WHEN amount >= 100000 THEN 'HIGH'
            WHEN amount >= 10000  THEN 'MEDIUM'
            ELSE 'LOW' END;
```
- A lookup can be a scalar subquery: `RETURN (SELECT max(rate) FROM cat.sch.rates r WHERE r.code = p_code)`. Use a parameter name that is not a column name (G32).
- If the function has a loop, use MANUAL. If `functions.fallback` is `python_udf`, write a `LANGUAGE PYTHON` UDF and flag it.
- If a view calls a scalar UDF that is a lookup, add `-- REVIEW: candidate to change to a join`.

## Table-valued functions

Inline TVF to SQL table function:
```sql
CREATE OR REPLACE FUNCTION dev_catalog.sales.fn_orders_by_date(p_date DATE)
RETURNS TABLE (order_id BIGINT, total_amount DECIMAL(19,4))
RETURN SELECT order_id, total_amount
       FROM dev_catalog.bronze.orders
       WHERE order_date = p_date;

-- Usage
SELECT * FROM dev_catalog.sales.fn_orders_by_date(DATE'2026-01-01');
```

Multi-statement TVF (`RETURNS @t TABLE` with INSERT or UPDATE on `@t`): change it to one SELECT with CTEs. Each `INSERT INTO @t` becomes a CTE or a `UNION ALL` branch. Each `UPDATE @t` becomes a CASE or a join in a subsequent CTE. If this is not possible, use MANUAL. Propose a procedure that writes a table, and a view on that table.

## Stored procedures

Use this when `stored_procedures` is true and `procedures.target` is `uc_procedure`.

```sql
CREATE OR REPLACE PROCEDURE dev_catalog.sales.usp_load_daily_sales(
    IN  p_load_date DATE,
    OUT p_rows_loaded BIGINT
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.usp_LoadDailySales'
AS BEGIN
  -- statements
END;

-- Call
DECLARE v_rows BIGINT;
CALL dev_catalog.sales.usp_load_daily_sales(DATE'2026-12-01', v_rows);
SELECT v_rows;
```
Rules:
- `LANGUAGE SQL` is mandatory. Use `SQL SECURITY INVOKER` by default: the body runs with the privileges of the caller.
- `SQL SECURITY DEFINER` runs the body with the privileges of the owner, as an `EXECUTE AS OWNER` procedure in SQL Server. It is available only on Databricks SQL. Use it only if the user confirms.
- A procedure returns the result set of the last query in its body. A read-only procedure can stay a procedure if `procedures.read_only_as` is `keep_procedure`.
- A job does not replace a procedure. A job schedules work. Use a job to replace a SQL Agent job that calls the procedure.
- Put the declarations first, in this sequence: variables, conditions, handlers, statements.
- An IN parameter can have `DEFAULT`. An OUT parameter cannot. After the first parameter with a default, all parameters must have a default.
- An OUT or INOUT argument in `CALL` must be a variable.
- `CREATE PROCEDURE` checks only the syntax. The semantic check occurs at `CALL`. Test each procedure with `CALL`.
- ODBC does not support `CALL`. Find how the source procedure is called (report, ETL tool, scheduler). Write it in the inventory.

If `procedures.target` is `notebook`: write one SQL notebook for each procedure. Use widgets for the parameters (`:p_load_date`). Put the body in one SQL scripting cell. `BEGIN ... END` must be the only statement in the cell. Run the notebook as a job task on the SQL warehouse.

If the procedure only returns a SELECT, use `procedures.read_only_as`. The parameters become the arguments of the table function.

A procedure converted to a table function loses the row sequence (G38):
- Each caller must add `ORDER BY`. Add `-- REVIEW: G38` and list the callers in the report.
- If the source has `TOP n`, keep `ORDER BY` and `LIMIT n` in the function. They select the rows. They do not guarantee the sequence for the caller.
- If the `ORDER BY` uses a parameter and an aggregate, calculate the aggregate in a subquery. Sort outside the subquery. Spark 4.3 rejects the aggregate in the same query (UNRESOLVED_COLUMN).

## Tables that procedures write

If a procedure writes a table that has no UC mapping, create the table in the target schema:
1. Write the DDL to `output/tables/<catalog>.<schema>.<table>.sql`. Use `CREATE TABLE IF NOT EXISTS`.
2. Get the columns and the types from `input/tables/columns.csv`. Change the types with `types-and-functions.md`.
3. Give the file the status REVIEW. Add the line `REVIEW: does not exist in UC yet`.
4. Use the target name in the procedure. Do not use a `todo_source` placeholder.
5. If `input/tables/columns.csv` does not have the table, get the types from the source code. Add `-- REVIEW` to each type that you inferred.
6. The new table is empty. If the target needs the old rows of SQL Server, list the data load in the report.

## Procedural statements

| T-SQL | Databricks | Status |
|---|---|---|
| `DECLARE @x INT = 0` | `DECLARE v_x INT DEFAULT 0;` | AUTO |
| `SET @x = ...` | `SET v_x = ...;` | AUTO |
| `SELECT @x = col FROM ...` | `SET v_x = (SELECT col FROM ...);` | REVIEW G19 |
| `IF ... BEGIN ... END ELSE ...` | `IF ... THEN ... ELSEIF ... ELSE ... END IF;` | AUTO |
| `WHILE c BEGIN ... END` | `WHILE c DO ... END WHILE;` | AUTO |
| `BREAK`, `CONTINUE` | `LEAVE label`, `ITERATE label` (the loop must have a label) | AUTO |
| Cursor | Set-based SQL. If not possible: `FOR r AS SELECT ... DO ... END FOR;` | REVIEW |
| `EXEC dbo.proc @a = 1` | `CALL cat.sch.proc(p_a => 1);` | AUTO |
| `EXEC sp_executesql @sql, N'@p INT', @p = 1` | `EXECUTE IMMEDIATE v_sql USING (1 AS p);` | REVIEW |
| Dynamic table name | `IDENTIFIER(v_name)` | REVIEW |
| `#temp`, `SELECT ... INTO #temp` | 1. Subquery or CTE in each statement. 2. `CREATE OR REPLACE TEMPORARY VIEW`, only if the view has no variables or parameters (G36). 3. A table in a work schema, if the data is large and many statements use it | REVIEW |
| `@t TABLE (...)` | Subquery or CTE. Same rules as `#temp`. | REVIEW |
| `TRY ... CATCH` | `DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ... END;` | REVIEW. `ERROR_MESSAGE()` has no direct equivalent. Use `RESIGNAL` to keep the error. |
| `RAISERROR`, `THROW` | `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '...';` | AUTO |
| `RETURN` (exit) | `LEAVE <label>` on a block with a label | AUTO |
| `RETURN @status` | OUT parameter | REVIEW. The callers change. |
| `PRINT` | Remove | AUTO |
| `WAITFOR` | Remove | MANUAL |

If a `CATCH` block only does `ROLLBACK` and raises the error again, remove it. In Databricks, the error stops the procedure and goes to the caller.

## Transactions

`BEGIN TRAN ... COMMIT` and `ROLLBACK`:
- Each DML statement on a Delta table is atomic.
- `BEGIN ATOMIC ... END` makes many statements atomic. Use it only if `atomic_blocks` is true and each table has `delta.feature.catalogManaged`.
- If not, make the procedure idempotent: use `MERGE`, `INSERT INTO ... REPLACE WHERE` or `INSERT OVERWRITE`. Then a new run after a failure gives the correct state. Add `-- REVIEW: source used one transaction for N tables`. Write what a partial failure leaves in each table.

## DML

| T-SQL | Databricks |
|---|---|
| `UPDATE t SET ... FROM t JOIN s ON ...` | `MERGE INTO t USING s ON ... WHEN MATCHED THEN UPDATE SET ...` |
| `DELETE t FROM t JOIN s ON ...` | `DELETE FROM t WHERE EXISTS (SELECT 1 FROM s WHERE ...)` |
| `MERGE ... WHEN NOT MATCHED BY SOURCE` | same |
| `TRUNCATE TABLE` and then `INSERT` | `INSERT OVERWRITE` (one atomic statement) |
| `OUTPUT inserted.*`, `OUTPUT deleted.*` | REWRITE. Calculate the changed rows first in a CTE or a temporary view. If later logic uses them: MANUAL. |
| `@@ROWCOUNT` | REWRITE. Count the rows before or after the DML with a filter on the load key. `@@ROWCOUNT` gives only the rows of the last statement. |
| `IDENTITY` and `SCOPE_IDENTITY()` | `GENERATED ALWAYS AS IDENTITY` exists. You cannot read the new value back. Use a business key or `uuid()`. MANUAL. |
| `INSERT ... EXEC proc` | MANUAL. The procedure writes a table. Then read the table. |

Note: `UPDATE ... FROM` with more than one matching source row updates one row with no error in SQL Server. `MERGE` gives an error. Make the source unique (aggregate or `ROW_NUMBER`) and add `-- REVIEW`.

## When to use MANUAL

- `OUTPUT` that later logic uses, `INSERT ... EXEC`, `SCOPE_IDENTITY`.
- A cursor with side effects that depend on the row sequence.
- XML functions (`.nodes()`, `.value()`), `HIERARCHYID`, spatial types.
- Linked servers, `OPENQUERY`, `OPENROWSET`, unless a federation mapping exists.
- Logic that reads SQL Server metadata (`sys.*`).
- A transaction on many tables, when `atomic_blocks` is false and the procedure cannot be idempotent.

## Table functions as procedures

Use this pattern only if `delivery.functions.table_functions_as` is `procedure_with_table`. Apply it to the TVFs in `table_functions_scope`.

### Design

Write the table to `output/tables/`, the procedure to `output/procedures/` and the view to `output/views/`. Get the column types from `input/tables/columns.csv`.

A TVF returns rows for its parameters. The procedure writes the same rows to a table. The table has one column for each parameter. The caller runs the procedure, then reads the table with a filter on the parameter columns.

| Source | Target |
|---|---|
| `dbo.fnOrdersByDay(@Day DATE)` | Table `<schema>.fn_orders_by_day_result`, procedure `<schema>.fn_orders_by_day_load`, view `<schema>.fn_orders_by_day` |
| `SELECT * FROM dbo.fnOrdersByDay('2026-01-01')` | `CALL <schema>.fn_orders_by_day_load(DATE'2026-01-01', v_rows);` then `SELECT * FROM <schema>.fn_orders_by_day WHERE param_day = DATE'2026-01-01';` |

```sql
CREATE TABLE IF NOT EXISTS dev_catalog.sales.fn_orders_by_day_result (
  param_day    DATE,             -- one column for each parameter, prefix param_
  order_id     BIGINT,
  total_amount DECIMAL(19,4),
  loaded_at    TIMESTAMP
)
CLUSTER BY (param_day);

CREATE OR REPLACE PROCEDURE dev_catalog.sales.fn_orders_by_day_load(
    IN  p_day  DATE,
    OUT p_rows BIGINT
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.fnOrdersByDay (table-valued function)'
AS BEGIN
  INSERT INTO dev_catalog.sales.fn_orders_by_day_result
  REPLACE WHERE param_day = p_day
  SELECT p_day, order_id, total_amount, current_timestamp()
  FROM dev_catalog.bronze.orders
  WHERE order_date = p_day;

  SET p_rows = (SELECT count(*) FROM dev_catalog.sales.fn_orders_by_day_result WHERE param_day = p_day);
END;

CREATE OR REPLACE VIEW dev_catalog.sales.fn_orders_by_day AS
SELECT * EXCEPT (loaded_at) FROM dev_catalog.sales.fn_orders_by_day_result;
```

### Rules

1. Names: the procedure must have a name that is different from all functions in the schema. Procedures and functions share one namespace. Use `<name>_load` for the procedure, `<name>_result` for the table and `<name>` for the view.
2. Parameter columns: name them `param_<name>`. Do not give a column the same name as a procedure parameter (G32).
3. Idempotency: `REPLACE WHERE` on the parameter columns. A second call with the same values replaces the rows. It does not add duplicates.
4. NULL parameters: if a parameter can be NULL, use `REPLACE WHERE param_x <=> p_x`. With `=`, a call with NULL fails with "Table does not support overwrite by expression" (probe P14). `<=>` works and stays idempotent (probe P11).
5. Many parameters: one column for each parameter, all in the `REPLACE WHERE` predicate and in `CLUSTER BY` (up to four).
6. Callers: give each caller the two statements: `CALL`, then `SELECT` with a filter. `CALL` cannot be used inside a query or in `CREATE TABLE ... AS` (probes P03, P04: PARSE_SYNTAX_ERROR). Code that used the TVF inside a query, a view or with `CROSS APPLY` must change to a join on the result table. List each such caller in the report.
7. Freshness: the table has the data of the last call. Write this in the report. If the caller needs fresh data, it must call the procedure first.
8. Concurrency: two calls with different parameters at the same time can conflict on one Delta table. `CLUSTER BY` the parameter columns lowers the risk. Write it in the report as REVIEW (probe P13).
9. Arguments: use typed literals, such as `DATE'2026-01-01'`. A string such as `'2026-01-01'` is cast to DATE with no error (probe P02), but the documentation requires the parameter type. OUT arguments must be variables. After an error, an OUT variable keeps its old value (probe P14).
10. Validation: `CREATE PROCEDURE` does not check the body. Run `CALL` in the sandbox schema for each procedure (probe P12).
11. Body: DDL (`CREATE TABLE IF NOT EXISTS`), `EXECUTE IMMEDIATE` with `IDENTIFIER`, and nested `CALL` work in the body (probes P06, P07, P08). A temporary view that uses a parameter or a variable fails at `CALL` with LOCAL_VARIABLE_IN_TEMP_OBJECT_DEFINITION (probe P09, G36).

### Status

A TVF converted with this pattern is REVIEW, because the callers change. List in the report: the table, the procedure, the view, the call pattern and the freshness note.

The rules above come from `tests/uc_procedure_probe.sql` on Databricks SQL 2026.49 (`tests/uc_procedure_probe_results.md`). Probe P13 (two calls at the same time) is not done. Until it is done, flag concurrency as REVIEW. Run the probe again after a major SQL warehouse upgrade.
