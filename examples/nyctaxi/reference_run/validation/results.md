# Validation results

Run: 2026-12-21. Session time zone UTC. Schema dev_catalog.sandbox. Data dev_catalog.sandbox.trips_test (1012 rows).
Method: examples/nyctaxi/databricks/02_compare_pattern.sql. All columns as STRING. FLOAT and DOUBLE rounded to 6 decimals. EXCEPT ALL in both directions. Different rows = rows only in SQL Server + rows only in Databricks.
Sequence: the manifest sequence. The tables daily_borough_summary and trip_anomaly were empty before the first call.

| # | Case | Result | Different rows |
|---|---|---|---|
| 1 | fn_zip_borough | PASS | 0 |
| 2 | fn_trip_minutes | PASS | 0 |
| 3 | tvf_trips_by_day_2016_02_15 | PASS | 0 |
| 4 | vw_daily_trip_stats | PASS | 0 |
| 5 | vw_borough_flows | PASS | 0 |
| 6 | vw_long_trips | PASS | 0 |
| 7 | usp_load_daily_summary_runs | PASS | 0 |
| 8 | usp_load_daily_summary_table | PASS | 0 |
| 9 | usp_flag_anomalies_run1 | PASS | 0 |
| 10 | usp_flag_anomalies_run2 | PASS | 0 |
| 11 | usp_flag_anomalies_table | PASS | 0 |
| 12 | usp_flag_anomalies_error | PASS | 0 |
| 13 | usp_get_zip_report_10001_trips | PASS | 0 |
| 14 | usp_get_zip_report_10001_fare | PASS | 0 |
| 15 | usp_get_zip_report_10001_fare_uppercase | PASS | 0 |

## Notes

* Case 4, attempt 1: FAIL, 56 rows (28 + 28). Only AvgMinutes was different (G08). Example: 2016-02-01 SQL Server 12, Databricks 12.5.
* Case 4, attempt 2: PASS, 0 rows. The view uses CAST(avg(x) AS INT) (decision 15, semantics.integer_avg keep_int). avg_minutes is INT.
* Case 12: the call raised [USER_RAISED_EXCEPTION] SQLSTATE 45000 with the message 'FromDay must be before or equal to ToDay'. The message is the same as in the CSV. trip_anomaly kept its 2 rows.
* Cases 14 and 15: in this run, two expected files had names that differ only by case. A case-insensitive file system renamed one of them. The files had the same content. The kit now names case 15 usp_get_zip_report_10001_fare_uppercase (decision 16).
* Cases 13 to 15: usp_get_zip_report is a table function. The calls are SELECT * FROM dev_catalog.sandbox.usp_get_zip_report(10001, '<order>').
* Case 12 ran after cases 13 to 15. Cases 13 to 15 only read data, so the sequence has no effect.
* Run outputs of usp_load_daily_summary were in dev_catalog.sandbox.zz_test_load_runs. The table was dropped at the end of the test (decision 17).
