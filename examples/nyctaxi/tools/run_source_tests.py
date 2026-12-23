"""
Runs the source objects on a real SQL Server and writes the expected results.

1. Creates the database and the tables (source/setup/00_schema.sql).
2. Loads data/trips.csv into dbo.Trips.
3. Creates the source objects in input/ (functions, views, procedures).
4. Runs each test case and writes expected_results/<case>.csv and expected_results/manifest.md.

Environment variables: MSSQL_HOST (default localhost), MSSQL_PORT (1433), MSSQL_USER (sa), MSSQL_PASSWORD.
Usage: python3 tools/run_source_tests.py
"""
import csv
import datetime as dt
import decimal
import os
import re
from pathlib import Path

import pymssql

HERE = Path(__file__).resolve().parents[1]
SOURCE = HERE / "source"
OUT = HERE / "expected_results"

# Deployment order: dependencies first.
OBJECTS = [
    "functions/dbo.fnZipBorough.sql",
    "functions/dbo.fnTripMinutes.sql",
    "functions/dbo.fnTripsByDay.sql",
    "views/dbo.vw_DailyTripStats.sql",
    "views/dbo.vw_BoroughFlows.sql",
    "views/dbo.vw_LongTrips.sql",
    "procedures/dbo.usp_LoadDailySummary.sql",
    "procedures/dbo.usp_FlagAnomalies.sql",
    "procedures/dbo.usp_GetZipReport.sql",
]

ZIPS = [None, 7311, 10001, 10282, 10283, 10301, 10314, 10451, 10475, 11004, 11201, 11256, 11257, 11697, 11698, 99999]
TIME_PAIRS = [
    ("2016-02-15 10:00:59", "2016-02-15 10:01:00"),
    ("2016-02-15 10:00:00", "2016-02-15 10:00:59"),
    ("2016-02-15 09:00:30", "2016-02-15 10:00:00"),
    ("2016-02-15 23:59:59", "2016-02-16 00:00:00"),
    ("2016-02-15 12:00:00", "2016-02-15 11:55:00"),
    ("2016-02-15 12:00:30", "2016-02-15 11:59:59"),
]


def connect(database=None):
    conn = pymssql.connect(
        server=os.environ.get("MSSQL_HOST", "localhost"),
        port=os.environ.get("MSSQL_PORT", "1433"),
        user=os.environ.get("MSSQL_USER", "sa"),
        password=os.environ["MSSQL_PASSWORD"],
        database=database or "master",
        autocommit=True,
    )
    return conn


def batches(sql_text):
    return [b for b in re.split(r"^\s*GO\s*$", sql_text, flags=re.M | re.I) if b.strip()]


def run_batches(conn, sql_text):
    cur = conn.cursor()
    for batch in batches(sql_text):
        cur.execute(batch)


def to_text(value):
    if value is None:
        return ""
    if isinstance(value, dt.datetime):
        return value.strftime("%Y-%m-%d %H:%M:%S")
    if isinstance(value, dt.date):
        return value.isoformat()
    if isinstance(value, float):
        return repr(value)
    if isinstance(value, decimal.Decimal):
        return format(value, "f")
    return str(value)


def write_csv(name, columns, rows):
    with (OUT / f"{name}.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(columns)
        w.writerows([[to_text(v) for v in r] for r in rows])


def query(conn, sql, params=None):
    cur = conn.cursor()
    cur.execute(sql, params)
    cols = [c[0] for c in cur.description]
    return cols, cur.fetchall()


def main():
    OUT.mkdir(exist_ok=True)
    manifest = ["# Expected results from SQL Server", "",
                "Each file is the result of one test case on SQL Server with data/trips.csv.", "",
                "| Case | File | Statement |", "|---|---|---|"]

    master = connect()
    master.cursor().execute("IF DB_ID('NycTaxi') IS NOT NULL BEGIN ALTER DATABASE NycTaxi SET SINGLE_USER "
                            "WITH ROLLBACK IMMEDIATE; DROP DATABASE NycTaxi; END")
    run_batches(master, (SOURCE / "setup" / "00_schema.sql").read_text())
    version = query(master, "SELECT @@VERSION")[1][0][0].splitlines()[0]
    master.close()

    conn = connect("NycTaxi")
    cur = conn.cursor()
    with (HERE / "data" / "trips.csv").open(newline="") as f:
        rows = [tuple(v if v != "" else None for v in r) for r in list(csv.reader(f))[1:]]
    cur.executemany("INSERT INTO dbo.Trips VALUES (%s, %s, %s, %s, %s, %s)", rows)
    loaded = query(conn, "SELECT COUNT(*) FROM dbo.Trips")[1][0][0]

    for obj in OBJECTS:
        run_batches(conn, (SOURCE / "input" / obj).read_text())

    cur.execute("SET LANGUAGE us_english; SET DATEFIRST 7;")

    def case(name, sql, params=None):
        cols, data = query(conn, sql, params)
        write_csv(name, cols, data)
        manifest.append(f"| {name} | {name}.csv | `{' '.join(sql.split())}` |")

    zip_values = " UNION ALL ".join(f"SELECT {'NULL' if z is None else z} AS Zip" for z in ZIPS)
    case("fn_zip_borough", f"SELECT Zip, dbo.fnZipBorough(Zip) AS Borough FROM ({zip_values}) z ORDER BY Zip")
    pair_values = " UNION ALL ".join(
        f"SELECT CAST('{a}' AS DATETIME2(0)) AS StartTs, CAST('{b}' AS DATETIME2(0)) AS EndTs" for a, b in TIME_PAIRS)
    case("fn_trip_minutes",
         f"SELECT StartTs, EndTs, dbo.fnTripMinutes(StartTs, EndTs) AS TripMinutes FROM ({pair_values}) p ORDER BY StartTs, EndTs")
    case("tvf_trips_by_day_2016_02_15",
         "SELECT * FROM dbo.fnTripsByDay('2016-02-15') ORDER BY TpepPickupDatetime, TpepDropoffDatetime, PickupZip")
    case("vw_daily_trip_stats", "SELECT * FROM dbo.vw_DailyTripStats ORDER BY TripDate")
    case("vw_borough_flows", "SELECT * FROM dbo.vw_BoroughFlows ORDER BY PickupBorough, DropoffBorough")
    case("vw_long_trips", "SELECT * FROM dbo.vw_LongTrips ORDER BY TripMinutes DESC, TpepPickupDatetime")

    # usp_LoadDailySummary: first run inserts, second run updates and inserts 0 rows.
    runs = []
    for day in ["2016-02-15", "2016-02-15", "2016-02-13"]:
        cur.execute("DECLARE @r INT; EXEC dbo.usp_LoadDailySummary @Day = %s, @RowsInserted = @r OUTPUT; SELECT @r;", (day,))
        runs.append((day, cur.fetchone()[0]))
    write_csv("usp_load_daily_summary_runs", ["Day", "RowsInserted"], runs)
    manifest.append("| usp_load_daily_summary_runs | usp_load_daily_summary_runs.csv | "
                    "`EXEC dbo.usp_LoadDailySummary` for 2016-02-15, 2016-02-15 again, 2016-02-13 |")
    case("usp_load_daily_summary_table",
         "SELECT TripDate, Borough, Trips, TotalFare FROM dbo.DailyBoroughSummary ORDER BY TripDate, Borough")

    # usp_FlagAnomalies: two runs on the same range must give the same rows (idempotent).
    case("usp_flag_anomalies_run1", "EXEC dbo.usp_FlagAnomalies @FromDay = '2016-02-14', @ToDay = '2016-02-16'")
    case("usp_flag_anomalies_run2", "EXEC dbo.usp_FlagAnomalies @FromDay = '2016-02-14', @ToDay = '2016-02-16'")
    case("usp_flag_anomalies_table",
         "SELECT TripDate, TpepPickupDatetime, PickupZip, Reason FROM dbo.TripAnomaly "
         "ORDER BY TripDate, TpepPickupDatetime, Reason")
    try:
        cur.execute("EXEC dbo.usp_FlagAnomalies @FromDay = '2016-02-16', @ToDay = '2016-02-14'")
        error = ("no error", "")
    except pymssql.Error as exc:
        raw = exc.args[1] if len(exc.args) > 1 else str(exc)
        raw = raw.decode(errors="replace") if isinstance(raw, bytes) else raw
        error = (type(exc).__name__, raw.split("DB-Lib")[0].strip())
    write_csv("usp_flag_anomalies_error", ["ErrorType", "Message"], [error])
    manifest.append("| usp_flag_anomalies_error | usp_flag_anomalies_error.csv | "
                    "`EXEC dbo.usp_FlagAnomalies @FromDay = '2016-02-16', @ToDay = '2016-02-14'` |")

    # File names must not differ only by case. Windows and macOS file systems ignore case.
    for order_by, suffix in [("trips", "trips"), ("fare", "fare"), ("FARE", "fare_uppercase")]:
        case(f"usp_get_zip_report_10001_{suffix}",
             f"EXEC dbo.usp_GetZipReport @Zip = 10001, @OrderBy = '{order_by}'")

    manifest[3:3] = [f"Engine: {version}", f"Rows in dbo.Trips: {loaded}", ""]
    (OUT / "manifest.md").write_text("\n".join(manifest) + "\n")
    print(f"{version}. Rows loaded: {loaded}. Cases written: {len(list(OUT.glob('*.csv')))}.")


if __name__ == "__main__":
    main()
