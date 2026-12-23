# Decisions log

The agent writes each answer from the user here. The agent reads this file at the start of each session. Do not delete lines. To change a decision, add a new line that replaces it.

| # | Date | Subject | Question | Answer | Applies to |
|---|---|---|---|---|---|
| 1 | 2026-12-21 | Project | Project name and source database | project.name nyctaxi-example. source_database NycTaxi. | All objects |
| 2 | 2026-12-21 | Target | Target and sandbox schema | NycTaxi.dbo maps to dev_catalog.sandbox. This is also the sandbox schema. | All objects |
| 3 | 2026-12-21 | Naming | Case of target names | naming.case snake_case | All objects |
| 4 | 2026-12-21 | Test data | Volume folder | /Volumes/dev_catalog/sandbox/files/nyctaxi | Phase 4 |
| 5 | 2026-12-21 | Mapping | UC table for dbo.Trips | dev_catalog.sandbox.trips_test. Do not use samples.nyctaxi.trips. | All objects |
| 6 | 2026-12-21 | Mapping | Columns of dbo.Trips | TpepPickupDatetime -> tpep_pickup_datetime, TpepDropoffDatetime -> tpep_dropoff_datetime, TripDistance -> trip_distance, FareAmount -> fare_amount, PickupZip -> pickup_zip, DropoffZip -> dropoff_zip | All objects |
| 7 | 2026-12-21 | Mapping | dbo.DailyBoroughSummary and dbo.TripAnomaly do not exist in UC | Create them in dev_catalog.sandbox with the types of examples/nyctaxi/source/setup/00_schema.sql | usp_LoadDailySummary, usp_FlagAnomalies |
| 8 | 2026-12-21 | Semantics | String case | string_case_handling utf8_lcase | All objects |
| 9 | 2026-12-21 | Semantics | Trailing spaces | trailing_spaces rtrim | All objects |
| 10 | 2026-12-21 | Semantics | Timestamps and time zone | datetime_type timestamp. source_server_timezone UTC. Session time zone UTC. | All objects |
| 11 | 2026-12-21 | Semantics | DATEFIRST | datefirst 7 | vw_DailyTripStats |
| 12 | 2026-12-21 | Delivery | Procedures | procedures.target uc_procedure. procedures.read_only_as table_function. | All procedures |
| 13 | 2026-12-21 | Test | Approval to write | Approved for dev_catalog.sandbox in this run. No other schema. | Phase 4 |
| 14 | 2026-12-21 | Test | Comparison | Use 02_compare_pattern.sql. Round FLOAT and DOUBLE to 6 decimals. Two fix attempts for each object. | Phase 4 |
| 15 | 2026-12-21 | Semantics | G08: AVG of INT | semantics.integer_avg keep_int. Use CAST(avg(x) AS INT). It cuts toward zero, as T-SQL. | All objects (vw_DailyTripStats) |
| 16 | 2026-12-21 | Test | Expected file for usp_get_zip_report_10001_fare | Use the renamed file. The fare and FARE files have the same content. A case-insensitive file system renamed one of them. The kit now names the second file usp_get_zip_report_10001_fare_uppercase. | Phase 4 |
| 17 | 2026-12-21 | Test | Test table zz_test_load_runs | Keep it during the test. Drop it at the end of the test. | Phase 4 |
