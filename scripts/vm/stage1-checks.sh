#!/bin/bash
set -euo pipefail
BASE=http://127.0.0.1:5230
ID=$(cat /home/ubuntu/.course/control-id)
echo "CONTROL_ID=$ID"

echo "=== stop db ==="
cd /home/ubuntu/stand
sudo docker compose stop db
set +e
curl -sS --max-time 5 -o /tmp/hz.txt -w "HEALTH_HTTP %{http_code}\n" "$BASE/healthz"
curl -sS --max-time 5 -H @"/home/ubuntu/.course-api-header" -w "MEMO_HTTP %{http_code}\n" "$BASE/api/memos/$ID"
set -e
sudo docker compose start db
for _ in $(seq 1 30); do
  sudo docker compose exec db pg_isready -h 127.0.0.1 -U postgres && break
  sleep 1
done
sleep 2
curl -fsS --max-time 5 "$BASE/healthz"; echo
curl -sS --max-time 5 -H @"/home/ubuntu/.course-api-header" -w "\nMEMO_AFTER_DB %{http_code}\n" "$BASE/api/memos/$ID" | tail -5
echo CHECKS_OK
