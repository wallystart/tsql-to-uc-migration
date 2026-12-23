# UC procedure probe: results

SQL warehouse version: Databricks SQL 2026.49
Date: 2026-12-22
Method: each probe as a separate statement. Cleanup block run at the end.

| Probe | What it checks | Expected | Observed | Error class |
|---|---|---|---|---|
| P01 | REPLACE WHERE with a variable, idempotent call | UNKNOWN. Pass: 1 row | Pass. Two calls left 1 row. | none |
| P02 | String literal for a DATE parameter | Error or implicit cast | Implicit cast. No error. | none |
| P03 | CALL inside a query | Syntax error | Syntax error | PARSE_SYNTAX_ERROR |
| P04 | Result set of a procedure in CREATE TABLE AS | Syntax error | CALL shows rows. CREATE TABLE ... AS CALL fails. | PARSE_SYNTAX_ERROR |
| P05 | Procedure with the name of a function | Error | Error | ROUTINE_ALREADY_EXISTS |
| P06 | DDL in the body | UNKNOWN | Pass | none |
| P07 | EXECUTE IMMEDIATE with IDENTIFIER in the body | UNKNOWN | Pass | none |
| P08 | Nested CALL | Works | Pass | none |
| P09 | Temporary view with a parameter | UNKNOWN | The CALL fails. The view is not made. | LOCAL_VARIABLE_IN_TEMP_OBJECT_DEFINITION |
| P10 | Procedure reads a table function | See P01 | Pass (P01) | none |
| P11 | NULL parameter with <=> in REPLACE WHERE | UNKNOWN | Pass. 1 row with a NULL date. | none |
| P12 | Body checked only at CALL | CREATE works, CALL fails | As expected | TABLE_OR_VIEW_NOT_FOUND |
| P13 | Two calls at the same time (manual, job) | UNKNOWN | Not done | n/a |
| P14 | NULL parameter with =, OUT value after an error | Error, OUT unchanged | Error "Table does not support overwrite by expression". OUT stayed -1. | none given |

Rules updated from these results: `skills/tsql-to-databricks-sql/references/objects-and-procedural.md`, section "Table functions as procedures", rules 4, 6, 9, 10 and 11. G36 in `semantic-gotchas.md`.
