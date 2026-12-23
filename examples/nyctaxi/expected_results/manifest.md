# Expected results from SQL Server

Each file is the result of one test case on SQL Server with data/trips.csv.
Engine: Microsoft SQL Server 2022 (RTM-CU28-GDR) (KB5133578) - 16.0.4335.5 (X64) 
Rows in dbo.Trips: 1012


| Case | File | Statement |
|---|---|---|
| fn_zip_borough | fn_zip_borough.csv | `SELECT Zip, dbo.fnZipBorough(Zip) AS Borough FROM (SELECT NULL AS Zip UNION ALL SELECT 7311 AS Zip UNION ALL SELECT 10001 AS Zip UNION ALL SELECT 10282 AS Zip UNION ALL SELECT 10283 AS Zip UNION ALL SELECT 10301 AS Zip UNION ALL SELECT 10314 AS Zip UNION ALL SELECT 10451 AS Zip UNION ALL SELECT 10475 AS Zip UNION ALL SELECT 11004 AS Zip UNION ALL SELECT 11201 AS Zip UNION ALL SELECT 11256 AS Zip UNION ALL SELECT 11257 AS Zip UNION ALL SELECT 11697 AS Zip UNION ALL SELECT 11698 AS Zip UNION ALL SELECT 99999 AS Zip) z ORDER BY Zip` |
| fn_trip_minutes | fn_trip_minutes.csv | `SELECT StartTs, EndTs, dbo.fnTripMinutes(StartTs, EndTs) AS TripMinutes FROM (SELECT CAST('2016-02-15 10:00:59' AS DATETIME2(0)) AS StartTs, CAST('2016-02-15 10:01:00' AS DATETIME2(0)) AS EndTs UNION ALL SELECT CAST('2016-02-15 10:00:00' AS DATETIME2(0)) AS StartTs, CAST('2016-02-15 10:00:59' AS DATETIME2(0)) AS EndTs UNION ALL SELECT CAST('2016-02-15 09:00:30' AS DATETIME2(0)) AS StartTs, CAST('2016-02-15 10:00:00' AS DATETIME2(0)) AS EndTs UNION ALL SELECT CAST('2016-02-15 23:59:59' AS DATETIME2(0)) AS StartTs, CAST('2016-02-16 00:00:00' AS DATETIME2(0)) AS EndTs UNION ALL SELECT CAST('2016-02-15 12:00:00' AS DATETIME2(0)) AS StartTs, CAST('2016-02-15 11:55:00' AS DATETIME2(0)) AS EndTs UNION ALL SELECT CAST('2016-02-15 12:00:30' AS DATETIME2(0)) AS StartTs, CAST('2016-02-15 11:59:59' AS DATETIME2(0)) AS EndTs) p ORDER BY StartTs, EndTs` |
| tvf_trips_by_day_2016_02_15 | tvf_trips_by_day_2016_02_15.csv | `SELECT * FROM dbo.fnTripsByDay('2016-02-15') ORDER BY TpepPickupDatetime, TpepDropoffDatetime, PickupZip` |
| vw_daily_trip_stats | vw_daily_trip_stats.csv | `SELECT * FROM dbo.vw_DailyTripStats ORDER BY TripDate` |
| vw_borough_flows | vw_borough_flows.csv | `SELECT * FROM dbo.vw_BoroughFlows ORDER BY PickupBorough, DropoffBorough` |
| vw_long_trips | vw_long_trips.csv | `SELECT * FROM dbo.vw_LongTrips ORDER BY TripMinutes DESC, TpepPickupDatetime` |
| usp_load_daily_summary_runs | usp_load_daily_summary_runs.csv | `EXEC dbo.usp_LoadDailySummary` for 2016-02-15, 2016-02-15 again, 2016-02-13 |
| usp_load_daily_summary_table | usp_load_daily_summary_table.csv | `SELECT TripDate, Borough, Trips, TotalFare FROM dbo.DailyBoroughSummary ORDER BY TripDate, Borough` |
| usp_flag_anomalies_run1 | usp_flag_anomalies_run1.csv | `EXEC dbo.usp_FlagAnomalies @FromDay = '2016-02-14', @ToDay = '2016-02-16'` |
| usp_flag_anomalies_run2 | usp_flag_anomalies_run2.csv | `EXEC dbo.usp_FlagAnomalies @FromDay = '2016-02-14', @ToDay = '2016-02-16'` |
| usp_flag_anomalies_table | usp_flag_anomalies_table.csv | `SELECT TripDate, TpepPickupDatetime, PickupZip, Reason FROM dbo.TripAnomaly ORDER BY TripDate, TpepPickupDatetime, Reason` |
| usp_flag_anomalies_error | usp_flag_anomalies_error.csv | `EXEC dbo.usp_FlagAnomalies @FromDay = '2016-02-16', @ToDay = '2016-02-14'` |
| usp_get_zip_report_10001_trips | usp_get_zip_report_10001_trips.csv | `EXEC dbo.usp_GetZipReport @Zip = 10001, @OrderBy = 'trips'` |
| usp_get_zip_report_10001_fare | usp_get_zip_report_10001_fare.csv | `EXEC dbo.usp_GetZipReport @Zip = 10001, @OrderBy = 'fare'` |
| usp_get_zip_report_10001_fare_uppercase | usp_get_zip_report_10001_fare_uppercase.csv | `EXEC dbo.usp_GetZipReport @Zip = 10001, @OrderBy = 'FARE'` |
