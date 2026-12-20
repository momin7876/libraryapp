"""Prints one table row per Locust run from results/*_stats.csv (the 'Aggregated' line)."""
import csv
import glob
import os

print(f"{'Run':<14}{'Requests':>10}{'Failures':>10}{'Avg ms':>9}{'p95 ms':>9}{'Max ms':>9}{'Req/s':>9}")
for path in sorted(glob.glob("results/*_stats.csv")):
    with open(path) as f:
        for row in csv.DictReader(f):
            if row["Name"] == "Aggregated":
                print(f"{os.path.basename(path)[:-10]:<14}{row['Request Count']:>10}{row['Failure Count']:>10}"
                      f"{float(row['Average Response Time']):>9.1f}{row['95%']:>9}"
                      f"{float(row['Max Response Time']):>9.0f}{float(row['Requests/s']):>9.2f}")
