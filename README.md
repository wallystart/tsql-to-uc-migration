# T-SQL to Unity Catalog migration kit

This kit converts SQL Server views, functions and stored procedures to Databricks SQL objects in Unity Catalog (UC). The objects run on a SQL warehouse. Genie Code does the conversion in agent mode. Genie Code asks you for each decision that changes results.

## When to use this kit

Databricks has two tools that convert T-SQL: Lakebridge (with the Morpheus transpiler) and Genie Migrate. Use them when you can. They are fast and Morpheus can guarantee equivalent results. See `docs/databricks-tooling.md`.

Use this kit in these two situations:

1. You have limited access.
   - Lakebridge needs the Databricks CLI on your computer and a download from Maven Central. An isolated environment often does not allow this.
   - Genie Migrate needs a workspace administrator to turn on the "Migration Projects" preview.
   - This kit needs only Genie Code in agent mode, a SQL warehouse and a workspace folder.
2. You want more control of the migration.
   - You define the target and the semantic rules before the conversion, not after it.
   - You approve each decision that changes results. Genie Code does not guess.
   - Each answer goes into a log. All objects use the same decisions.

## What this kit adds to a converter

| Item | Converter only | With this kit |
|---|---|---|
| References to existing UC objects | The converter changes `dbo.Orders` to a name. It does not know which UC table replaces it. | Genie Code finds candidates in UC, gives each a score, and asks you to confirm. It records the mapping of the tables and the columns. |
| Semantic rules (case of strings, trailing spaces, time zone) | The converter selects a rule or writes a warning for each object | The data owner selects each rule one time in `config/target.yaml`. All objects use it. |
| Differences that give no error | Depends on the converter | The checklist in `semantic-gotchas.md`. The column "Tested" shows the items that a local test checks. |
| Decisions | In chat messages | In `config/decisions.md`. Genie Code does not ask the same question again. |
| Tests | Syntax check. You must test with data. | Deployment to a sandbox schema, smoke tests, comparison with the source. Genie Code asks before it writes. |
| Reply style of Genie Code | Long replies | Short replies in Simplified Technical English (`AGENTS.md`) |

You can also use the two methods together. Convert with Genie Migrate or Morpheus. Then use this kit for the references, the review and the tests. Genie Migrate can use the skill `tsql-to-databricks-sql` as a custom migration skill.

To compare the methods, convert the files in `examples/input/` with each tool. Compare the result with `examples/expected_output/` and run the local tests.

## Contents

| Path | Purpose |
|---|---|
| `AGENTS.md` | Instructions for Genie Code: workflow, rules, reply style. Genie Code reads this file automatically. |
| `START_PROMPT.md` | The prompt that starts a session |
| `config/target.yaml` | The target definition. Fill in the values that you know. Genie Code asks for the others. |
| `config/decisions.md` | The log of your answers. Genie Code writes it. |
| `input/` | Put the SQL Server scripts here. Use one object for each file. `input/tables/columns.csv` has the columns and the types of the tables. |
| `output/` | Genie Code writes the converted objects, the tests and the reports here |
| `skills/tsql-to-databricks-sql/` | Conversion rules: data types, functions, objects, procedural code, semantic differences, UC object discovery |
| `skills/ste-writing/` | Rules for Simplified Technical English |
| `tools/extract_definitions.sql` | Exports the definitions and the column types from SQL Server |
| `tools/uc_discovery.sql` | Read-only queries that find UC objects |
| `docs/databricks-tooling.md` | Databricks migration tools (Lakebridge, Genie Migrate) and how to use them with this kit |
| `examples/input/`, `examples/expected_output/` | Sales example: a view, a function and a procedure, with the expected conversion |
| `examples/nyctaxi/` | NYC taxi scenario: 9 source objects that ran on a real SQL Server 2022. It has the test data, the expected results of 15 cases, and one complete reference run. See `examples/nyctaxi/README.md`. |
| `tests/` | Local tests of the rules and of the expected output |

## Installation

1. Copy this folder to the workspace. Use one of these methods:
   - Git folder. Use this method if the environment has Git.
   - If the environment has no Git, import the zip with Workspace > Import. Check that the folder structure is kept.
2. Copy the two folders in `skills/` to one of these locations:
   - `/Users/<your user>/.assistant/skills/` (only for you)
   - `Workspace/.assistant/skills/` (for all users, administrators only)
3. Optional: copy section 1 of `AGENTS.md` to `/Users/<your user>/.assistant_instructions.md`. Then Genie Code uses the reply style in all folders.

## Modes

| Mode | Start prompt | What it does |
|---|---|---|
| Guided | `START_PROMPT.md` | Phases 0 to 5. Genie Code asks each decision that changes results, deploys to a sandbox and tests. |
| Quick conversion | `START_QUICK_PROMPT.md` | Phases 0 to 3. No questions. Genie Code uses defaults, puts placeholders for unknown sources, keeps the source behavior, and writes all questions to `output/98_quick_review.md`. No deployment and no tests. Phase 4 is required before you use an object. |

Table-valued functions can become procedures that write a table. Tell Genie Code in Phase 0, or add the optional line in `START_QUICK_PROMPT.md`. Before you use this option, run `tests/uc_procedure_probe.sql` one time (see `tests/uc_procedure_probe_results.md`).

## Procedure

1. Run `tools/extract_definitions.sql` on the SQL Server database.
2. Save each definition as `input/<views|functions|procedures>/<schema>.<object>.sql`. You can also paste SQL in the Genie Code chat. Genie Code saves it.
   - Save the result of query 4 as `input/tables/columns.csv`, with the header row.
3. Open a file in this folder. Open Genie Code in agent mode.
4. Paste the text in `START_PROMPT.md`.
5. Answer the questions. Write "go" to start the next phase.

Genie Code does these phases:

| Phase | Result |
|---|---|
| 0. Goal | Genie Code asks what you want to do |
| 1. Target check | Values in `config/target.yaml` |
| 2. Inventory and references | `output/00_inventory.md`. Genie Code finds the UC object for each reference and asks you to confirm. |
| 3. Conversion | `output/<type>/<catalog>.<schema>.<name>.sql`. New tables are in `output/tables/`. |
| 4. Test | `output/validation/`. Genie Code asks before it writes to the sandbox schema. |
| 5. Report | `output/99_migration_report.md` |

## Decisions that you must make

These decisions change results. The data owner must approve them.

| Decision | Why | Setting in `config/target.yaml` |
|---|---|---|
| Case of strings | SQL Server compares strings without case. Databricks compares strings with case. Joins can lose rows. | `semantics.string_case_handling` |
| Trailing spaces | SQL Server ignores trailing spaces in `=` | `semantics.trailing_spaces` |
| Timestamps | DATETIME has no time zone | `semantics.datetime_type`, `source_server_timezone` |
| Procedures | A UC procedure keeps the logic in UC with grants. A notebook in a job is the alternative if the SQL warehouse does not support procedures. A job schedules both. | `delivery.procedures.target` |
| Source tables | Delta tables in UC, Lakehouse Federation, or both | `source_tables.strategy` |

## Dry run

Use the sales example for a short test:

1. Copy the files in `examples/input/` to `input/`.
2. Run the procedure above. Use a sandbox schema.
3. Compare the result with `examples/expected_output/`.

Use the NYC taxi scenario to compare results with a real SQL Server. Follow the procedure in `examples/nyctaxi/README.md`.

## Local tests

The tests check the Databricks behavior of the rules. They also run the expected output of the sales example on sample data. They compare it with the result that the T-SQL rules give.

The tests need Python 3 and Java 17 or later. Run them on Linux, macOS or WSL. On Windows without WSL, Spark cannot write local tables until `winutils.exe` is installed and `HADOOP_HOME` is set.

```
pip install pyspark sqlglot
python3 tests/local_spark_checks.py
```

The tests use open-source Apache Spark 4.x. Spark does not have `CREATE PROCEDURE`. Do the final test on a SQL warehouse (Phase 4). `tests/RESULTS.md` has the last results.
