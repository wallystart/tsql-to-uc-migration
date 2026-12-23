# Inventory

Project: nyctaxi-example. Source: NycTaxi.dbo. Target: dev_catalog.sandbox (also the sandbox schema).

## Objects in dependency order

| # | Source object | Type | Target object | Target type | Depends on |
|---|---|---|---|---|---|
| 1 | dbo.fnZipBorough | Scalar UDF (IF chain) | dev_catalog.sandbox.fn_zip_borough | SQL UDF (CASE) | none |
| 2 | dbo.fnTripMinutes | Scalar UDF | dev_catalog.sandbox.fn_trip_minutes | SQL UDF | none |
| 3 | dbo.fnTripsByDay | Inline TVF | dev_catalog.sandbox.fn_trips_by_day | SQL table function | trips_test, fn_trip_minutes |
| 4 | dbo.vw_DailyTripStats | View | dev_catalog.sandbox.vw_daily_trip_stats | View | trips_test, fn_trip_minutes |
| 5 | dbo.vw_BoroughFlows | View | dev_catalog.sandbox.vw_borough_flows | View | trips_test, fn_zip_borough |
| 6 | dbo.vw_LongTrips | View | dev_catalog.sandbox.vw_long_trips | View | trips_test, fn_trip_minutes |
| 7 | dbo.usp_LoadDailySummary | Procedure (writes) | dev_catalog.sandbox.usp_load_daily_summary | UC procedure | trips_test, daily_borough_summary, fn_zip_borough |
| 8 | dbo.usp_FlagAnomalies | Procedure (writes) | dev_catalog.sandbox.usp_flag_anomalies | UC procedure | trips_test, trip_anomaly |
| 9 | dbo.usp_GetZipReport | Procedure (read-only) | dev_catalog.sandbox.usp_get_zip_report | SQL table function (read_only_as) | trips_test, fn_zip_borough |

## References

| Reference | Mapping | Source of the mapping |
|---|---|---|
| dbo.Trips | dev_catalog.sandbox.trips_test | User decision 5 and 6. samples.nyctaxi.trips is not used. |
| dbo.DailyBoroughSummary | dev_catalog.sandbox.daily_borough_summary | User decision 7. The agent creates it with the types of 00_schema.sql. |
| dbo.TripAnomaly | dev_catalog.sandbox.trip_anomaly | User decision 7. The agent creates it with the types of 00_schema.sql. |
| dbo.fnZipBorough, dbo.fnTripMinutes | Internal dependency | input/functions |

## Risk flags

| Object | Flags |
|---|---|
| fn_zip_borough | IF chain to CASE. The sequence of WHEN clauses must stay. |
| fn_trip_minutes | G09 DATEDIFF(MINUTE) counts boundaries. |
| fn_trips_by_day | FLOAT division with ROUND. G37 guard kept. |
| vw_daily_trip_stats | G11 DATEPART(weekday), DATENAME. G08 AVG of INT. G07 int / int. |
| vw_borough_flows | G01 lowercase literal with _CI_ collation. G06 ISNULL. |
| vw_long_trips | TOP 100 PERCENT with ORDER BY. G05 CONCAT with NULL and INT. CONVERT style 112. G09. |
| usp_load_daily_summary | G36 #temp. UPDATE ... FROM (G33). G35 @@ROWCOUNT. Transaction. TRY/CATCH. G13 GETDATE(). |
| usp_flag_anomalies | RAISERROR. WHILE over dates. G35 @@ROWCOUNT sum. Default parameter. Result set. G37. |
| usp_get_zip_report | sp_executesql. Dynamic ORDER BY. TOP 10 with ORDER BY. |

## Callers

The callers of the procedures are not known. The test calls them with CALL. ODBC does not support CALL.
