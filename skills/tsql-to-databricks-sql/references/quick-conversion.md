# Quick conversion mode

Use this mode when the user selects option 5 in Phase 0, or uses `START_QUICK_PROMPT.md`. The mode does Phases 0 to 3 with no questions. It writes all assumptions and all questions to one review file at the end.

## 1. Rules

1. Do not ask questions during the conversion. Use the defaults in section 2.
2. Ask one time, before the conversion, only for a blocking problem in section 4.
3. Do not run statements that write. Read-only discovery queries are permitted.
4. Do not deploy and do not test. Phase 4 is not part of this mode. Phase 4 is required before a person uses an object. Write this in the review file (section 5).
5. Keep the behavior of the source, also when it looks like a bug (`AGENTS.md`, section 5).
6. Write each assumption to `config/decisions.md` with the subject `QUICK DEFAULT`.
7. At the end, write `output/98_quick_review.md` (section 5) and give one status reply.

## 2. Defaults

Use this sequence. The first item that has a value wins:
1. The start prompt.
2. `config/decisions.md`.
3. `config/target.yaml`.
4. The defaults in the table. Use them only for `CHANGE_ME` or missing values.

If the start prompt and `config/target.yaml` have different values, use the start prompt. Update `config/target.yaml`. Add a line to `config/decisions.md`. Do not ask.

| Setting | Default | Reason |
|---|---|---|
| Target `<catalog>.<schema>` | The value in the start prompt. If there is no value: `todo_target.<source schema>` | Valid names. A find and replace changes them later. |
| `naming.case` | `snake_case` | |
| `string_case_handling` | `utf8_lcase` | The output keeps the original case. See the note on G01 below. |
| `trailing_spaces` | `rtrim` | Same result as SQL Server |
| `datetime_type` | `timestamp_ntz` | No time zone, as DATETIME |
| `source_server_timezone` | `UTC` | Assumption. List it in the review file. |
| `datefirst` | `7` | SQL Server default for us_english |
| `integer_avg` | `keep_int` | Same result as SQL Server |
| `procedures.target` | `uc_procedure` | |
| `procedures.read_only_as` | `table_function` | |
| `functions.table_functions_as` | `table_function` | Change it if the start prompt says so |
| `functions.fallback` | `manual` | |

Note on G01: the user can select `upper`. Use it if the SQL warehouse does not support collations. Then comparisons and joins use `upper(a) = upper(b)`. For the two options, use the rules for `GROUP BY`, `DISTINCT`, constant values and join performance in `semantic-gotchas.md`, section "G01 in GROUP BY and DISTINCT".

## 3. References

### Tables that the objects read

For each table, view or function that is not in `input/` and that no procedure writes:
1. Use `config/target.yaml` and `config/decisions.md` if they have a mapping.
2. If not, run the discovery queries. Accept a candidate automatically only if all of these are true: score 90 or more, a lead of 30 points or more on the next candidate, and all source columns found. Write it to the review file as `AUTO-MAPPED`.
3. If not, use a placeholder: `todo_source.<source schema>.<source name in snake_case>`. Example: `dbo.PolicyCoverage` becomes `todo_source.dbo.policy_coverage`.
4. With a placeholder, change the source column names to snake_case. Example: `FareAmount` becomes `fare_amount`. These names are assumptions. Write each one to the column mapping in the review file.
5. Give the object the status BLOCKED-SOURCE, or BLOCKED-SOURCE + REVIEW if it has `-- REVIEW` items. The SQL is complete, but it cannot run until the placeholders are replaced.

### Tables that the procedures write

If a procedure writes a table that has no mapping, do steps 1 and 2 above. If there is no result, create the table in the target schema. Use the rules in `objects-and-procedural.md`, section "Tables that procedures write". Do not use a placeholder.

### Names and types

- Output column names: use snake_case for all columns of views, functions and tables.
- Column types: get them from `input/tables/columns.csv`. If the file does not exist, get the types from the source code. Add `-- REVIEW` to each type that you inferred.

## 4. Blocking problems (the only reasons to ask)

Ask one time, before Phase 3, only if one of these occurs. Put all items in one reply.
- A file cannot be parsed as T-SQL, or a file has more than one object.
- Two files give the same target name.

For all other problems, use the defaults and write the item to the review file.

## 5. Review file: `output/98_quick_review.md`

Start the file with this warning. Do not make it shorter:

```
Do not use these objects before Phase 4 is complete. No object was executed. The code can have errors that only a run finds.
Example: in a test of this mode, an ORDER BY with a parameter and an aggregate looked correct. Spark rejected it at the first run.
```

Then write these sections, in this sequence:

1. **Summary**: counts by status (AUTO, REVIEW, MANUAL, BLOCKED-SOURCE, BLOCKED-SOURCE + REVIEW), number of placeholders, number of SOURCE-ISSUE items.
2. **Assumptions**: one row for each default that was used. Columns: setting, value used, alternative, objects affected.
3. **Sources to resolve**:
   - Table mapping: one row for each placeholder. Columns: placeholder, source name, objects that use it, UC table (empty).
   - Column mapping: one row for each column of each placeholder. Columns: placeholder, source column, source type, name used in the code, UC column (empty).
   - The user completes the empty columns. If a UC column has a different name, replacement of the table name is not sufficient.
4. **Tables to create**: one row for each table in `output/tables/`. Columns: table, source, procedure that writes it. Write "does not exist in UC yet".
5. **Auto-mapped sources**: one row for each candidate that was accepted automatically, with its score.
6. **REVIEW items**: grouped by gotcha ID.
7. **SOURCE-ISSUE items**: possible bugs or bad practices in the source. The conversion keeps them. One row for each item: object, line, description, risk.
8. **Questions for the review**: closed questions with numbered options and a suggested answer (`AGENTS.md` format). Put the questions that change the most objects first.
9. **Next steps**: replace the placeholders and the column names, answer the questions, create the tables, then run Phase 4 in the normal mode. Phase 4 is required.
