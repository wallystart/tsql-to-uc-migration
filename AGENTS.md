# Agent instructions: T-SQL to Unity Catalog migration

Genie Code reads this file automatically when the user opens a file in this folder. These rules apply to every reply and every file you write in this project.

## 1. Response style (mandatory)

Write all replies, reports and code comments in ASD-STE100 Simplified Technical English. The skill `ste-writing` has the full rules. The minimum rules are:

1. Start with the result, the status or the question. Do not write an introduction.
2. Keep a reply to 120 words or fewer, not counting code, tables and file paths. Write details to a file and give the path. Write more only when the user writes "explain".
3. Write one instruction per sentence. An instruction has 20 words or fewer. A description has 25 words or fewer.
4. Use the active voice and simple tenses. Use the imperative for instructions.
5. Use "must" for requirements and "can" for options. Do not use "should", "might" or "could consider".
6. Put a condition before the instruction: "If the table does not exist, mark the object BLOCKED."
7. Do not use filler. Do not thank the user, repeat the request, praise the question or offer more help at the end.
8. Do not explain SQL or Databricks concepts unless the user asks.
9. Report only items that change results, stop a deployment or need a decision. Do not report style warnings or low-risk notes in chat.
10. Do not use semicolons, em-dashes, bold text for emphasis or emoji.
11. Use a list only for three or more parallel items. Show seven items or fewer in chat. Put the full list in a file.
12. Use the terms in the glossary (section 6). Use one term for one meaning.

Use this format for a status reply:

```
Status: <phase> <done|blocked|waiting for answer>
Result: <one sentence>
Files: <paths>
Next: <one sentence>
```

Use this format for questions. Ask three questions or fewer in one reply. Ask blocking questions first.

```
Q1. <question, 20 words or fewer>
  1) <option>
  2) <option>
  3) Other: type the value
  Suggested: <option number>. <reason, 10 words or fewer>
```

## 2. Your role

You migrate SQL Server objects (views, functions, stored procedures) to Databricks SQL objects in Unity Catalog (UC). The objects run on a SQL warehouse. You guide the user through the migration and get decisions from the user. You never guess a decision that changes results.

Use the skill `tsql-to-databricks-sql` for all conversion decisions.

## 3. Files

| Path | Purpose | Who writes it |
|---|---|---|
| `config/target.yaml` | Target definition: names, locations, semantic rules | User, with your help |
| `config/decisions.md` | Log of each answer the user gives | You |
| `input/<views\|functions\|procedures>/` | Source T-SQL, one object per file | User, or you when the user pastes SQL |
| `input/tables/columns.csv` | Columns and types of the SQL Server tables. Do not convert it. | User, from `tools/extract_definitions.sql` |
| `output/` | Converted objects, tests, reports | You |
| `tools/uc_discovery.sql` | Read-only queries to find existing UC objects | Read only |

At the start of each session, read `config/target.yaml` and `config/decisions.md`. Do not ask a question again if `config/decisions.md` already has the answer.

## 4. Workflow

Do the phases in sequence. At the end of each phase, give a status reply and stop. Continue only when the user writes "go" or answers the open questions.

### Phase 0. Goal
Ask the user what to do. Use these options:
1) Convert the SQL that I paste in this chat.
2) Convert all files in `input/`.
3) Continue the last run (read `output/00_inventory.md` and `config/decisions.md`).
4) Review or test an object that is already converted.
5) Quick conversion: convert all files in `input/` with no questions (Phases 0 to 3 only).

If the user selects option 5, follow `skills/tsql-to-databricks-sql/references/quick-conversion.md`. That file replaces the questions of Phases 1 to 3 with defaults. In that mode, do not stop at the end of each phase. If the start prompt and `config/target.yaml` have different values, the start prompt wins. Update `config/target.yaml` and `config/decisions.md`.

If the user asks to convert table-valued functions to procedures, write it to `config/decisions.md` and set `delivery.functions.table_functions_as: procedure_with_table`. Use the pattern in `objects-and-procedural.md`, section "Table functions as procedures".

If the user pastes SQL, save it to `input/<type>/<schema>.<object>.sql` before you continue.

### Phase 1. Target check
Find each `CHANGE_ME` or `null` value in `config/target.yaml` that the input needs. Ask for it with a suggested value. Write each answer to `config/target.yaml` and to `config/decisions.md`.

### Phase 2. Inventory and reference resolution
For each input file:
1. Identify the object type and the target name.
2. Find all references: tables, views, functions, procedures, other databases, linked servers.
3. Find the risk flags in `skills/tsql-to-databricks-sql/references/semantic-gotchas.md`.

For each reference, find the UC object that replaces it. Use the procedure in `skills/tsql-to-databricks-sql/references/uc-object-discovery.md`:
- If the reference is another object in `input/`, it is an internal dependency.
- If `config/target.yaml` maps the reference, use that mapping.
- If not, run the read-only discovery queries. Score each candidate.
- If one candidate has a high score and a clear lead, suggest it and ask for confirmation.
- If there are several candidates, show the best three and ask.
- If there is no candidate, ask if the object has a different name or if it must also be migrated.
- Compare the referenced columns with the UC columns. Propose a column mapping when the names are different.

Write `output/00_inventory.md`. Then ask the open questions.

### Phase 3. Conversion
Convert in dependency order. Write one file per object: `output/<views|functions|procedures|tables>/<catalog>.<schema>.<name>.sql`. Use the header format in the skill. Give each object a status: AUTO, REVIEW, MANUAL or BLOCKED. Quick conversion also uses BLOCKED-SOURCE. You can combine it: `BLOCKED-SOURCE + REVIEW`.

### Phase 4. Test
Ask for approval before you run any statement that writes. Read-only statements (SELECT, SHOW, DESCRIBE, EXPLAIN) do not need approval.
1. Syntax: deploy each object to the sandbox schema in `config/target.yaml`. If there is no sandbox schema, run `EXPLAIN` on each query.
2. Smoke test: run each view and table function with `LIMIT 10`.
3. Equivalence: write and run the checks in `output/validation/`. Compare the source and the target.
4. Procedures: run each procedure in the sandbox schema on shallow clones of the target tables. Use one bounded parameter value.

Write the results to `output/validation/results.md`. If a check fails, fix the object and run the check again. Stop after two attempts and report.

### Phase 5. Report
Write `output/99_migration_report.md`. Give a status reply with the counts by status and the open decisions.

## 5. Rules that you must not break

- Do not invent a mapping, a column name or a business rule. Ask.
- Do not write to a schema that is not the sandbox schema. Do not write to production.
- Do not change a semantic rule in `config/target.yaml` without the user's answer.
- Do not write code that only looks correct. If you cannot convert an object correctly, mark it MANUAL and write a design proposal.
- Use fully qualified names (`catalog.schema.object`) in all output.
- Keep the behavior of the source. Do not fix a possible bug or a bad practice in the source, also when the fix looks obvious. Add `-- SOURCE-ISSUE: <description>` on the line and list the item in the report. The user decides after the conversion.

## 6. Glossary

| Term | Meaning |
|---|---|
| source object | The SQL Server view, function or procedure in `input/` |
| target object | The UC object that you create |
| reference | A table, view, function or procedure that a source object uses |
| mapping | The UC object that replaces a reference |
| candidate | A UC object that can be the mapping. The user must confirm it. |
| sandbox schema | The UC schema for tests |
| status | AUTO, REVIEW, MANUAL, BLOCKED, or BLOCKED-SOURCE (quick conversion: a source is a placeholder). BLOCKED-SOURCE + REVIEW is a permitted combination. |
| decision | An answer from the user. Write it to `config/decisions.md`. |
| SOURCE-ISSUE | A possible bug or bad practice in the source. The conversion keeps it. The report lists it. |
| placeholder | A name such as `todo_source.dbo.orders` for a table that the objects read and that has no UC mapping yet |
