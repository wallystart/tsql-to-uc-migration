#!/usr/bin/env bash
# Starts SQL Server in Docker, loads the data, creates the source objects
# and writes the expected results to expected_results/.
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo "Copy .env.example to .env and set MSSQL_PASSWORD." >&2
  exit 1
fi
set -a; source .env; set +a

docker compose up -d
echo "Waiting for SQL Server to be healthy..."
until [ "$(docker inspect -f '{{.State.Health.Status}}' tsql-kit-mssql)" = "healthy" ]; do sleep 5; done

python3 -m pip install --quiet pymssql
python3 tools/build_test_data.py
python3 tools/run_source_tests.py

echo "Done. Files: expected_results/. Stop the server with: docker compose down"
