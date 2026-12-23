---
name: tsql-to-databricks-sql
description: Converts SQL Server (T-SQL) views, functions and stored procedures to Databricks SQL objects in Unity Catalog for a SQL warehouse. Use it to convert T-SQL, to find the UC objects that replace SQL Server tables, and to review converted code for differences in results.
---

# T-SQL to Databricks SQL (Unity Catalog)

This skill converts SQL Server objects to Unity Catalog (UC) objects that run on a SQL warehouse. The file `config/target.yaml` defines the target. Do not use a value that is not in that file or in `config/decisions.md`.

Write all text, comments and replies in Simplified Technical English. Use the skill `ste-writing`.

## Reference files

| File | Read it when |
|---|---|
| `references/uc-object-discovery.md` | You must find the UC object for a reference |
| `references/types-and-functions.md` | You convert data types, functions or query syntax |
| `references/objects-and-procedural.md` | You convert views, functions, procedures or procedural code |
| `references/semantic-gotchas.md` | You do the inventory (risk flags) and the review of each converted object |

## Procedure for one object

1. Identify the object type: view, scalar UDF, inline TVF, multi-statement TVF, or procedure. For a procedure, identify if it writes data or only returns a SELECT.
2. Resolve each reference. Use `uc-object-discovery.md`. Use fully qualified names: `catalog.schema.object`.
3. Select the target object type. Use the table below and the `delivery` section of `config/target.yaml`.
4. Convert the syntax. Use `types-and-functions.md`.
5. Convert the procedural logic. Use `objects-and-procedural.md`. Use set-based SQL when the result is the same.
6. Do the review with the checklist in `semantic-gotchas.md`. For each item, apply the rule in `config/target.yaml`, or add `-- REVIEW: <ID> <reason>` on the line.
7. Give the object a status.

## Status

| Status | Meaning |
|---|---|
| AUTO | The conversion is mechanical. There is no difference in results. |
| REVIEW | The conversion is complete. It has one or more `-- REVIEW` items. A person must approve each item. |
| MANUAL | A correct conversion is not possible with the available features. The file has a design proposal, not code. |
| BLOCKED | A reference has no mapping, or the object is out of scope. |
| BLOCKED-SOURCE | Quick conversion only. The SQL is complete, but it reads a `todo_source` placeholder. It cannot run. |

You can combine BLOCKED-SOURCE with REVIEW: `BLOCKED-SOURCE + REVIEW`. Use the combined status when the file also has `-- REVIEW` items. In the counts, count the file one time under the combined status.

## Object type mapping

| SQL Server | Databricks | Note |
|---|---|---|
| View | `CREATE OR REPLACE VIEW` | Materialized view only if `delivery.views.materialized` lists it |
| Scalar UDF, one expression (or a set of IF statements that you can change to CASE) | SQL UDF: `RETURNS <type> RETURN <expr>` | The expression can have a scalar subquery |
| Scalar UDF with loops | MANUAL, or Python UDF if `functions.fallback` is `python_udf` | |
| Inline TVF | SQL table function: `RETURNS TABLE (...) RETURN SELECT ...` | |
| Multi-statement TVF | One SELECT with CTEs, as a table function | If not possible: MANUAL |
| Procedure that writes data | `CREATE PROCEDURE ... LANGUAGE SQL SQL SECURITY INVOKER` | Or a notebook, if `procedures.target` is `notebook` |
| Procedure that only returns a SELECT | The value of `procedures.read_only_as` | |
| Synonym | View | |
| Trigger, CLR, SQL Agent job, linked server | BLOCKED (out of scope) | |

## Output file header

Each output file starts with this header:

```sql
-- ============================================================================
-- Source     : input/<folder>/<file>.sql (<SQL Server object type>)
-- Target     : <catalog>.<schema>.<name> (<Databricks object type>)
-- Status     : AUTO | REVIEW | MANUAL | BLOCKED | BLOCKED-SOURCE | BLOCKED-SOURCE + REVIEW
-- Depends on : <UC objects>
-- Changes    : <one line for each change in behavior or REVIEW item>
-- ============================================================================
```

## Rules

- Use fully qualified names. Do not use `USE` statements. Do not use the PATH setting.
- Change `[name]` and `"name"` to snake_case, or to `` `name` `` if the name has spaces. In Databricks, double quotes make a string literal, not an identifier.
- Use the UC column names. Get them from `information_schema.columns` or from `column_mapping`. Do not guess them. For a placeholder, use the source names in snake_case (`quick-conversion.md`).
- Get the SQL Server column types from `input/tables/columns.csv`, if the file exists. Do not convert the files in `input/tables/`.
- Remove: `GO`, `SET NOCOUNT ON`, `SET ANSI_NULLS`, `SET QUOTED_IDENTIFIER`, table hints such as `WITH (NOLOCK)`, `OPTION (...)`, `WITH SCHEMABINDING`, `WITH ENCRYPTION`, and the `N` prefix of string literals.
- Keep the source comments that describe business rules.
- Add a prefix to procedure parameters (`p_`) and local variables (`v_`). In Databricks, a column name wins over a variable with the same name. This can change a filter with no error.
- Do not write code that only looks correct. Use MANUAL.

## Features on a SQL warehouse

| Feature | Status | Flag in `config/target.yaml` |
|---|---|---|
| SQL scripting (`BEGIN...END`, `DECLARE`, `IF`, `WHILE`, `FOR`, handlers) | GA | `sql_scripting` |
| `CREATE PROCEDURE`, `CALL` | GA (Databricks SQL, Databricks Runtime 17.0 and above). Some translated docs still show Public Preview. | `stored_procedures` |
| `WITH RECURSIVE` | GA | `recursive_cte` |
| `BEGIN ATOMIC` | Preview. Tables need `delta.feature.catalogManaged`. | `atomic_blocks` |
| `EXECUTE IMMEDIATE` | GA | none |

If the flag of a feature is false, do not use the feature. Use the alternative in `objects-and-procedural.md`, or use MANUAL.
