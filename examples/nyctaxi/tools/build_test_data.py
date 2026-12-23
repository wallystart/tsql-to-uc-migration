"""
Builds data/trips.csv: the rows from samples.nyctaxi.trips plus edge-case rows.
Load the same file on the two sides (SQL Server and Unity Catalog). Then the results can be equal.

Input : data/trips_uc_sample.csv (export of samples.nyctaxi.trips, timestamps in UTC)
Output: data/trips.csv (timestamps as 'yyyy-MM-dd HH:mm:ss', no time zone)
"""
import csv
from pathlib import Path

HERE = Path(__file__).resolve().parents[1]
SRC = HERE / "data" / "trips_uc_sample.csv"
OUT = HERE / "data" / "trips.csv"
COLS = ["tpep_pickup_datetime", "tpep_dropoff_datetime", "trip_distance", "fare_amount", "pickup_zip", "dropoff_zip"]

# Each edge row tests one or more rules. Empty string = NULL.
EDGE_ROWS = [
    # pickup, dropoff, distance, fare, pickup_zip, dropoff_zip    # purpose
    ("2016-02-15 10:00:59", "2016-02-15 10:01:00", "0.1", "3", "10001", "10002"),   # 1 minute boundary in 1 second
    ("2016-02-15 09:00:30", "2016-02-15 10:00:00", "5.0", "30", "10001", "11201"),  # 59.5 min, 60 boundaries
    ("2016-02-15 23:50:00", "2016-02-16 00:20:00", "4.0", "20", "10451", "10001"),  # crosses midnight
    ("2016-02-15 12:00:00", "2016-02-15 11:55:00", "1.0", "6", "10301", "10301"),   # negative duration
    ("2016-02-15 13:00:00", "2016-02-15 13:10:00", "0", "12", "11201", "11201"),    # zero distance
    ("2016-02-15 14:00:00", "2016-02-15 14:05:00", "0.1", "52", "11256", "11257"),  # high fare per mile, Brooklyn/Queens limit
    ("2016-02-15 15:00:00", "2016-02-15 15:20:00", "3.0", "15", "", "10001"),       # NULL pickup zip
    ("2016-02-15 16:00:00", "2016-02-15 16:20:00", "3.0", "15", "10001", ""),       # NULL dropoff zip
    ("2016-02-15 17:00:00", "2016-02-15 17:20:00", "3.0", "", "10282", "10283"),    # NULL fare, Manhattan limit
    ("2016-02-15 18:00:00", "2016-02-15 19:30:00", "20.0", "70", "7311", "10001"),  # Outside NYC, long trip
    ("2016-02-15 20:00:00", "2016-02-15 20:10:00", "2.0", "9", "11004", "11697"),   # Queens limits
    ("2016-02-16 08:00:00", "2016-02-16 08:00:00", "0", "0", "10001", "10001"),     # zero duration, zero fare
]


def fmt_ts(value: str) -> str:
    # 2016-02-13T21:47:53.000Z -> 2016-02-13 21:47:53
    return value.replace("T", " ").replace("Z", "").split(".")[0]


def main() -> None:
    with SRC.open(newline="") as f:
        rows = [[fmt_ts(r[COLS[0]]), fmt_ts(r[COLS[1]])] + [r[c] for c in COLS[2:]] for r in csv.DictReader(f)]
    rows.extend([list(r) for r in EDGE_ROWS])
    with OUT.open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(COLS)
        w.writerows(rows)
    print(f"{OUT.name}: {len(rows)} rows ({len(rows) - len(EDGE_ROWS)} from UC, {len(EDGE_ROWS)} edge cases)")


if __name__ == "__main__":
    main()
