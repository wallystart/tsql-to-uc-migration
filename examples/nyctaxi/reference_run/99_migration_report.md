# Migration report

Project: nyctaxi-example. Source: NycTaxi.dbo. Target: dev_catalog.sandbox. Date: 2026-12-21.

## Result

9 objects converted and deployed. 2 tables created. 15 of 15 cases PASS.

| Status | Count | Objects |
|---|---|---|
| AUTO | 6 | fn_zip_borough, fn_trip_minutes, fn_trips_by_day, vw_daily_trip_stats, vw_borough_flows, vw_long_trips |
| REVIEW | 3 | usp_load_daily_summary, usp_flag_anomalies, usp_get_zip_report |
| MANUAL | 0 | |
| BLOCKED | 0 | |

The tables daily_borough_summary and trip_anomaly are AUTO (output/tables).

## Objects

| Source | Target | Type | Status | Cases |
|---|---|---|---|---|
| dbo.fnZipBorough | dev_catalog.sandbox.fn_zip_borough | SQL UDF | AUTO | 1 PASS |
| dbo.fnTripMinutes | dev_catalog.sandbox.fn_trip_minutes | SQL UDF | AUTO | 1 PASS |
| dbo.fnTripsByDay | dev_catalog.sandbox.fn_trips_by_day | Table function | AUTO | 1 PASS |
| dbo.vw_DailyTripStats | dev_catalog.sandbox.vw_daily_trip_stats | View | AUTO | 1 PASS (attempt 2) |
| dbo.vw_BoroughFlows | dev_catalog.sandbox.vw_borough_flows | View | AUTO | 1 PASS |
| dbo.vw_LongTrips | dev_catalog.sandbox.vw_long_trips | View | AUTO | 1 PASS |
| dbo.usp_LoadDailySummary | dev_catalog.sandbox.usp_load_daily_summary | UC procedure | REVIEW | 2 PASS |
| dbo.usp_FlagAnomalies | dev_catalog.sandbox.usp_flag_anomalies | UC procedure | REVIEW | 4 PASS |
| dbo.usp_GetZipReport | dev_catalog.sandbox.usp_get_zip_report | Table function | REVIEW | 3 PASS |

## Open items

Closed: G08 (decision 15, CAST(avg(x) AS INT)). File name of case 15 (decision 16). Test table dropped (decision 17).

1. Callers of the procedures must change EXEC to CALL. ODBC callers cannot use CALL. Callers of usp_get_zip_report must change EXEC to SELECT * FROM the table function.
2. vw_long_trips has no ORDER BY. Callers must sort.
3. usp_load_daily_summary has no TRY/CATCH. One MERGE is atomic.

## Changes made in the sandbox schema

* Tables: trips_test (1012 rows), daily_borough_summary, trip_anomaly. The test table zz_test_load_runs was dropped.
* Functions: fn_zip_borough, fn_trip_minutes, fn_trips_by_day, usp_get_zip_report.
* Views: vw_daily_trip_stats, vw_borough_flows, vw_long_trips.
* Procedures: usp_load_daily_summary, usp_flag_anomalies.
* No other schema was changed.

## Files

* output/00_inventory.md
* output/functions, output/views, output/procedures, output/tables
* output/validation/results.md
* config/target.yaml, config/decisions.md
