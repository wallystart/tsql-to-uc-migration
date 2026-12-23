# Databricks tools for SQL Server migration

This page compares the tools from Databricks with this kit. Use it to select the tool for each step. The information is from December 2026. Examine the links for the current status.

## 1. Tools from Databricks

| Tool | What it does | SQL Server | Status | Link |
|---|---|---|---|---|
| Lakebridge Analyzer | Scans SQL code. Reports the size, the complexity and the migration issues. | Yes | Open source (Databricks Labs) | https://databrickslabs.github.io/lakebridge/docs/overview |
| Lakebridge SQL Splitter | Splits files with many objects into one file for each object | Yes | Open source | https://databrickslabs.github.io/lakebridge/docs/getting_started/ |
| Lakebridge Morpheus transpiler | Converts T-SQL to Databricks SQL. The output header lists errors and warnings. No errors and no warnings means equivalent results. | Yes (`mssql`) | Open source. Recommended for SQL Server. | https://databrickslabs.github.io/lakebridge/docs/transpile/pluggable_transpilers/morpheus/ |
| Lakebridge BladeBridge transpiler | Converts many SQL dialects and ETL tools (SSIS, DataStage) | Yes | Open source | https://databrickslabs.github.io/lakebridge/docs/faq/ |
| Lakebridge Switch | Uses an LLM to convert code into notebooks | Not stated | Open source | https://databrickslabs.github.io/lakebridge/docs/transpile/overview |
| Lakebridge Reconcile | Compares the data in the source and in Databricks | Yes | Open source | https://databrickslabs.github.io/lakebridge/docs/overview |
| Genie Migrate (Lakebridge Agentic Converter) | Genie Code agents convert SQL files in a migration project, or with the `/migrate` command | Yes (T-SQL) | In the workspace. Some parts are Beta. | https://docs.databricks.com/aws/en/migration/lakebridge-agentic-converter |

Notes:
- Morpheus validates the output against Databricks SQL by default. It needs a workspace connection and the Databricks CLI.
- Genie Migrate converts up to 500 files in each run. It checks the syntax and the business logic of the output. You must still test the output with data.
- Genie Migrate can use a custom skill for recurring errors. The skill `tsql-to-databricks-sql` in this kit can be that skill.
- Users report that transpiler output for long procedures can be large and inconsistent. Split long procedures before conversion.

## 2. What this kit adds

The tools above convert code. This kit adds these steps:

| Step | Kit file |
|---|---|
| Define the target before conversion: catalogs, schemas, semantic rules | `config/target.yaml` |
| Find the existing UC object for each SQL Server reference. Ask the user to confirm. | `skills/tsql-to-databricks-sql/references/uc-object-discovery.md`, `tools/uc_discovery.sql` |
| Keep a log of the decisions of the user | `config/decisions.md` |
| Review each object for differences in results (36 items) | `skills/tsql-to-databricks-sql/references/semantic-gotchas.md` |
| Make Genie Code reply in short Simplified Technical English | `AGENTS.md`, `skills/ste-writing/SKILL.md` |
| Test in a sandbox schema before deployment | `AGENTS.md` Phase 4 |

## 3. Select a method

| Situation | Method |
|---|---|
| Fewer than 50 objects, or many references to existing UC objects | Use this kit only |
| Many objects, simple logic | Convert with Morpheus or Genie Migrate. Then use Phase 2 (references) and the review checklist of this kit on the output. |
| Long procedures with complex logic | Split them. Convert with Genie Migrate. Install the skill of this kit as a custom migration skill. |
| Validation of migrated tables (not code) | Lakebridge Reconcile |

## 4. Genie Code configuration

| Item | Location | Note |
|---|---|---|
| `AGENTS.md` | Any folder | Genie Code reads it when the user opens a file in that folder or in a subfolder |
| User instructions | `/Users/<user>/.assistant_instructions.md` | Only for that user. Limit: 20,000 characters. |
| Workspace instructions | `Workspace/.assistant_workspace_instructions.md` | Only administrators can edit it. It has priority over user instructions. |
| User skills | `/Users/<user>/.assistant/skills/<skill>/SKILL.md` | Genie Code loads a skill when the request agrees with its description |
| Workspace skills | `Workspace/.assistant/skills/<skill>/SKILL.md` | For all users of the workspace |

Source: https://docs.databricks.com/aws/en/genie-code/instructions and https://docs.databricks.com/aws/en/genie-code/skills

## 5. Simplified Technical English

ASD-STE100 is the standard. It is free at https://asd-ste100.org. The skill `ste-writing` gives a summary of the writing rules. It does not include the dictionary.
