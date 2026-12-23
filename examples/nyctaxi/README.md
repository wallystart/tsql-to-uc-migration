# NYC taxi example: a real SQL Server source

This example gives a SQL Server database with 3 views, 3 functions and 3 procedures on NYC taxi trips. The table `dbo.Trips` has the same columns as `samples.nyctaxi.trips` in Databricks, with SQL Server names. You run the objects on a real SQL Server to get the expected results. Then you convert the objects with the kit and compare the results in Databricks.

## Status

The source objects ran on Microsoft SQL Server 2022 (16.0.4335.5) with `data/trips.csv` (1012 rows). `expected_results/` has the results of that run. The run found one error in the first version of `dbo.usp_FlagAnomalies`: a division by zero, because SQL Server does not guarantee the evaluation sequence of `AND` (G37). The source now uses a `CASE` guard.

## Contents

| Path | Purpose |
|---|---|
| `source/setup/00_schema.sql` | Database (case-insensitive collation) and tables |
| `source/input/` | The 9 source objects. Copy them to the `input/` folder of the kit. |
| `source/input/tables/columns.csv` | Columns and types of the 3 tables. A person wrote it from `00_schema.sql`, in the format of query 4 of `tools/extract_definitions.sql`. |
| `data/trips_uc_sample.csv` | 1000 rows exported from `samples.nyctaxi.trips` (UTC) |
| `data/trips.csv` | The 1000 rows and 12 edge-case rows. Load this file on the two sides. |
| `docker-compose.yml`, `.env.example`, `run_source.sh` | SQL Server 2022 in Docker |
| `tools/build_test_data.py` | Makes `data/trips.csv` |
| `tools/run_source_tests.py` | Loads the data, creates the objects, runs the test cases on SQL Server |
| `expected_results/` | The results from SQL Server (one CSV for each case) and `manifest.md` |
| `databricks/01_load_test_data.sql` | Loads `data/trips.csv` into a sandbox table with the types of `samples.nyctaxi.trips` |
| `databricks/02_compare_pattern.sql` | Compares a converted object with the SQL Server result |
| `reference_run/` | The output of one complete run of the kit: 15 of 15 cases pass |
| `quick_run/` | The output of one quick conversion with a placeholder for `dbo.Trips`. See "Quick run" below. |

## Source objects and their risks

| Object | Type | Risks for the conversion |
|---|---|---|
| `dbo.fnZipBorough` | Scalar UDF | IF ... ELSE IF chain with overlapping ranges. The sequence is part of the logic. |
| `dbo.fnTripMinutes` | Scalar UDF | `DATEDIFF(MINUTE)` counts boundaries (G09) |
| `dbo.fnTripsByDay` | Inline TVF | Calls a UDF, FLOAT division, ROUND |
| `dbo.vw_DailyTripStats` | View | `DATENAME` and `DATEPART(weekday)` (G11), `AVG` of INT (G08), integer division (G07) |
| `dbo.vw_BoroughFlows` | View | Lowercase literal with case-insensitive collation (G01), `ISNULL` (G06) |
| `dbo.vw_LongTrips` | View | `TOP 100 PERCENT`, `CONCAT` with NULL and INT (G05), `CONVERT` style 112, filter on the boundary count |
| `dbo.usp_LoadDailySummary` | Procedure | Temp table (G36), `UPDATE ... FROM`, `@@ROWCOUNT` (G35), transaction, `TRY/CATCH`, `GETDATE()` |
| `dbo.usp_FlagAnomalies` | Procedure | `RAISERROR`, `WHILE` over dates, `@@ROWCOUNT` sum, default parameter, result set |
| `dbo.usp_GetZipReport` | Procedure (read-only) | `sp_executesql`, dynamic `ORDER BY`, `TOP 10` |

## Procedure

### 1. Get the expected results from SQL Server

You need Docker and Python 3.

```
cp .env.example .env        # set a strong password
./run_source.sh
```

The script starts SQL Server 2022, loads `data/trips.csv`, creates the objects, runs the cases and writes `expected_results/`. Stop the server with `docker compose down`.

### 2. Load the same data in Databricks

1. Upload `data/trips.csv` and `expected_results/` to a volume.
2. Run `databricks/01_load_test_data.sql`. It makes `<sandbox>.trips_test`.

### 3. Convert with the kit

1. Copy `source/input/*` to the `input/` folder of the kit.
2. Run the kit (`START_PROMPT.md`).
3. In Phase 2, the kit finds `samples.nyctaxi.trips` as the candidate for `dbo.Trips`. For this test, select `<sandbox>.trips_test`. It has the same data as SQL Server.
4. The kit asks for the tables `dbo.DailyBoroughSummary` and `dbo.TripAnomaly`. They do not exist in UC. Tell the kit to create them in the sandbox schema.

### 4. Compare

Use `databricks/02_compare_pattern.sql` for each case in `expected_results/manifest.md`. Each difference is a conversion error or a semantic rule that you did not apply.

## Quick run

`quick_run/` shows the output of the quick conversion mode. `dbo.fnTripsByDay` became a procedure that writes a table. The mode does not execute objects.

After the conversion, a local test ran the functions and the views on open-source Spark 4.3 with `data/trips.csv`:

| Cases | Local result |
|---|---|
| `fn_zip_borough`, `fn_trip_minutes`, the 3 views, the 3 cases of `usp_get_zip_report` | 8 of 8 equal to SQL Server |
| `tvf_trips_by_day` | The SELECT of the procedure gives the 40 correct rows. The procedure needs a SQL warehouse. |
| `usp_load_daily_summary` (2 cases), `usp_flag_anomalies` (4 cases) | Not run. Only the syntax of the body was checked. The procedures need a SQL warehouse. |

For the local test of `usp_get_zip_report`, the function name inside the body had two parts. Open-source Spark rejects three parts there.

## Notes

- Session settings in SQL Server: `SET LANGUAGE us_english` and `SET DATEFIRST 7`. The runner sets them.
- The session time zone in Databricks must be UTC. The CSV has UTC timestamps.
- `samples.nyctaxi.trips` has no NULL values, no negative durations and no edge cases. The 12 edge rows in `data/trips.csv` add them.
- The SQL Server image is for amd64. On Apple silicon, Docker runs it with emulation. It is slower.
