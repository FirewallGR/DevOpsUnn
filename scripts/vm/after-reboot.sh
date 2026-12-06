#!/bin/bash
set -euo pipefail
sleep 5
systemctl is-active docker || sudo systemctl start docker
cd /home/ubuntu/stand
sudo docker compose up -d db
for _ in $(seq 1 40); do
  sudo docker compose exec db pg_isready -h 127.0.0.1 -U postgres && break
  sleep 2
done
sudo systemctl restart course-app
sleep 3
systemctl is-enabled course-app
systemctl is-active course-app
sudo journalctl -u course-app -b -n 12 --no-pager
pid=$(systemctl show course-app -p MainPID --value)
echo "PROCESS_USER=$(ps -o user= -p "$pid")"
curl -fsS --max-time 5 http://127.0.0.1:5230/healthz
echo
ID=$(cat /home/ubuntu/.course/control-id)
echo "CONTROL_ID=$ID"
curl -sS --max-time 5 -H @"/home/ubuntu/.course-api-header" -w "\nMEMO_HTTP %{http_code}\n" "http://127.0.0.1:5230/api/memos/$ID" | tail -6
echo AFTER_REBOOT_OK
