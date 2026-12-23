# Quick conversion review

Do not use these objects before Phase 4 is complete. No object was executed. The code can have errors that only a run finds.
Example: in a test of this mode, an ORDER BY with a parameter and an aggregate looked correct. Spark rejected it at the first run.

Target schema: `dev_catalog.sandbox`. Source: 9 objects in `input/`. Output: 13 files.
The conversion did not run discovery queries, because no SQL warehouse was available.

## 1. Summary

| Status | Files |
|---|---|
| AUTO | 2 |
| REVIEW | 4 |
| MANUAL | 0 |
| BLOCKED-SOURCE | 2 |
| BLOCKED-SOURCE + REVIEW | 5 |

Placeholders: 1. SOURCE-ISSUE items: 6.

| Source object | Target file | Status |
|---|---|---|
| `dbo.fnZipBorough` | `functions/dev_catalog.sandbox.fn_zip_borough.sql` | AUTO |
| `dbo.fnTripMinutes` | `functions/dev_catalog.sandbox.fn_trip_minutes.sql` | AUTO |
| `dbo.fnTripsByDay` | `tables/dev_catalog.sandbox.fn_trips_by_day_result.sql` | REVIEW |
| `dbo.fnTripsByDay` | `procedures/dev_catalog.sandbox.fn_trips_by_day_load.sql` | BLOCKED-SOURCE + REVIEW |
| `dbo.fnTripsByDay` | `views/dev_catalog.sandbox.fn_trips_by_day.sql` | REVIEW |
| `dbo.vw_DailyTripStats` | `views/dev_catalog.sandbox.vw_daily_trip_stats.sql` | BLOCKED-SOURCE + REVIEW |
| `dbo.vw_BoroughFlows` | `views/dev_catalog.sandbox.vw_borough_flows.sql` | BLOCKED-SOURCE |
| `dbo.vw_LongTrips` | `views/dev_catalog.sandbox.vw_long_trips.sql` | BLOCKED-SOURCE |
| `dbo.usp_GetZipReport` | `functions/dev_catalog.sandbox.usp_get_zip_report.sql` | BLOCKED-SOURCE + REVIEW |
| `dbo.usp_LoadDailySummary` | `procedures/dev_catalog.sandbox.usp_load_daily_summary.sql` | BLOCKED-SOURCE + REVIEW |
| `dbo.usp_FlagAnomalies` | `procedures/dev_catalog.sandbox.usp_flag_anomalies.sql` | BLOCKED-SOURCE + REVIEW |
| `dbo.DailyBoroughSummary` | `tables/dev_catalog.sandbox.daily_borough_summary.sql` | REVIEW |
| `dbo.TripAnomaly` | `tables/dev_catalog.sandbox.trip_anomaly.sql` | REVIEW |

## 2. Assumptions

| Setting | Value used | Alternative | Objects affected |
|---|---|---|---|
| `string_case_handling` | `utf8_lcase` | `upper` | `vw_borough_flows`, `usp_load_daily_summary`, `usp_get_zip_report` |
| `trailing_spaces` | `rtrim` | `ignore` | The same three objects |
| `datetime_type` | `timestamp_ntz` | `timestamp` | `fn_trip_minutes` and the three tables |
| `source_server_timezone` | `UTC` | The time zone of the server | `usp_load_daily_summary` |
| `datefirst` | `7` | The value of the server | `vw_daily_trip_stats` |
| Session language | English | The language of the server | `vw_daily_trip_stats` |
| `integer_avg` | `keep_int` | `double` | `vw_daily_trip_stats` |
| `procedures.target` | `uc_procedure` | `notebook` | The three procedures |
| `procedures.read_only_as` | `table_function` | `keep_procedure` | `usp_get_zip_report` |
| `functions.table_functions_as` | `procedure_with_table` (start prompt) | `table_function` | `fn_trips_by_day` |

## 3. Sources to resolve

Table mapping. Complete the last column.

| Placeholder | Source name | Objects that use it | UC table |
|---|---|---|---|
| `todo_source.dbo.trips` | `dbo.Trips` | All 7 files with a BLOCKED-SOURCE status | |

Column mapping. The names in the code are assumptions. Complete the last column.

| Placeholder | Source column | Source type | Name in the code | UC column |
|---|---|---|---|---|
| `todo_source.dbo.trips` | `TpepPickupDatetime` | DATETIME2(0) | `tpep_pickup_datetime` | |
| `todo_source.dbo.trips` | `TpepDropoffDatetime` | DATETIME2(0) | `tpep_dropoff_datetime` | |
| `todo_source.dbo.trips` | `TripDistance` | FLOAT | `trip_distance` | |
| `todo_source.dbo.trips` | `FareAmount` | FLOAT | `fare_amount` | |
| `todo_source.dbo.trips` | `PickupZip` | INT | `pickup_zip` | |
| `todo_source.dbo.trips` | `DropoffZip` | INT | `dropoff_zip` | |

If a UC column has a different name, replacement of the table name is not sufficient. Change the column name in each file too.

## 4. Tables to create

| Table | Source | Procedure that writes it | Note |
|---|---|---|---|
| `dev_catalog.sandbox.daily_borough_summary` | `dbo.DailyBoroughSummary` | `usp_load_daily_summary` | Does not exist in UC yet |
| `dev_catalog.sandbox.trip_anomaly` | `dbo.TripAnomaly` | `usp_flag_anomalies` | Does not exist in UC yet |
| `dev_catalog.sandbox.fn_trips_by_day_result` | Result of `dbo.fnTripsByDay` | `fn_trips_by_day_load` | Does not exist in UC yet |

## 5. Auto-mapped sources

None.

## 6. REVIEW items

| ID | Object | Item |
|---|---|---|
| G01 | `usp_load_daily_summary` | Measure the performance of the join on `borough`. It uses a collation. |
| G11 | `vw_daily_trip_stats` | The name of the weekday depends on the locale. The number assumes `DATEFIRST` 7. |
| G13 | `usp_load_daily_summary` | `localtimestamp()` uses the session time zone. `GETDATE()` used the time zone of the server. |
| G31 | `usp_get_zip_report` | `p_order_by` has no length limit. The source cut the value to 20 characters. |
| G35 | `usp_load_daily_summary` | The count of the inserted rows and the `MERGE` are two statements |
| G38 | `usp_get_zip_report` | The table function does not guarantee the row sequence. The callers must add `ORDER BY`. |
| none | `usp_get_zip_report` | The callers change from `EXEC` to `SELECT * FROM` |
| none | `usp_flag_anomalies` | A failure in the loop keeps the days that are complete, as in the source |
| none | `fn_trips_by_day` | The callers change. Call `fn_trips_by_day_load`, then read the view with a filter on `param_day`. |
| none | `fn_trips_by_day` | The table has the data of the last call for each day |
| none | `fn_trips_by_day` | Two calls at the same time are not tested (probe P13) |
| none | `daily_borough_summary` | The table does not enforce the primary key of the source |
| none | The three tables | The tables do not exist in UC yet. The new tables are empty. |

## 7. SOURCE-ISSUE items

The conversion keeps these items.

| Object | Line in the target file | Description | Risk |
|---|---|---|---|
| `vw_borough_flows` | `route_code` | Bronx and Brooklyn have the same code, BRO | Two different routes have the same `route_code` |
| `vw_daily_trip_stats` | `pct_zero_distance` | Integer division cuts the percentage | A day with less than 1 percent shows 0 |
| `vw_long_trips` | End of file | The source has `ORDER BY` in a view | SQL Server does not guarantee the sequence |
| `usp_load_daily_summary` | `MERGE` | A borough with no more trips for the day keeps its old row | The summary can have incorrect rows after a correction |
| `usp_flag_anomalies` | `CASE` for `reason` | A trip with the two problems gets only one reason | The number of high fares can be too low |
| `usp_get_zip_report` | `ORDER BY` | An unknown value of `OrderBy` gives no error | A typing error gives a different report |

## 8. Questions for the review

Q1. Which UC table replaces `dbo.Trips`?
  1) Type the name of the table and complete the column mapping
  2) The table must also be migrated
  Suggested: 1. Seven files need it.

Q2. Do you approve the two new tables for `dbo.DailyBoroughSummary` and `dbo.TripAnomaly`?
  1) Yes. Create them in `dev_catalog.sandbox`.
  2) No. Type the names of the UC tables that exist.
  Suggested: 1. No mapping exists.

Q3. Must the new tables contain the old rows of SQL Server?
  1) Yes. Load the rows before the first run.
  2) No. Start with empty tables.
  Suggested: 1, if reports read old days.

Q4. What is the time zone of the source server?
  1) UTC
  2) Other: type the value
  Suggested: 2, if the server does not use UTC. It changes `updated_at`.

Q5. Can the callers of `usp_get_zip_report` add `ORDER BY`?
  1) Yes. Keep the table function.
  2) No. Set `procedures.read_only_as` to `keep_procedure`.
  Suggested: 1. Reports can read a table function.

Q6. Which SOURCE-ISSUE items must change after the migration?
  1) None
  2) Type the names of the objects
  Suggested: 1. Correct them after the results are equal.

## 9. Next steps

1. Answer Q1. Replace the placeholder and the column names.
2. Answer the other questions.
3. Create the tables in `tables/`.
4. Run Phase 4 in the normal mode. Phase 4 is required.
