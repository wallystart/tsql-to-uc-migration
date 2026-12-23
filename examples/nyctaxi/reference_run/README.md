# Reference run

This folder has the output of one complete run of the kit on the NYC taxi example. Genie Code made it in agent mode on 2026-12-21, with `AGENTS.md` and the two skills of the kit.

## Result

- 9 source objects converted and deployed to a sandbox schema on a SQL warehouse. 2 target tables created.
- 6 objects AUTO, 3 objects REVIEW (the procedures, because their callers must change). No object MANUAL or BLOCKED.
- 15 of 15 cases equal to the SQL Server results in `../expected_results/`.
- One case failed on the first attempt: `vw_daily_trip_stats`, column `avg_minutes` (G08). Genie Code stopped and asked for a decision. After the decision `integer_avg: keep_int`, the case passed.

## Use

- Compare a new run with this folder when you change the skills or `AGENTS.md`. A difference in the conversion or in the status of an object shows the effect of the change.
- Use it as a demo of the kit without a new run.

## Edits after the run

- The catalog and schema names changed to `dev_catalog.sandbox`. The SQL warehouse name was removed.
- In `validation/results.md`, case 15 has the new file name `usp_get_zip_report_10001_fare_uppercase`. The note explains the old name.
- `config/` has the `target.yaml` and `decisions.md` of the run, with the same name changes. Decision 16 describes the new file name.

There are no other changes. The SQL is the output of Genie Code.
