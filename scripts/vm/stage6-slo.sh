#!/bin/bash
set -euo pipefail
sleep 8
curl -sS -G 'http://127.0.0.1:19190/api/v1/query' --data-urlencode 'query=probe_success{job="blackbox",app="memos"}'
echo
# start receiver in background
python3 /home/ubuntu/monitor/receiver.py > /home/ubuntu/monitor/notifications.log 2>&1 &
echo $! > /tmp/receiver.pid
sleep 1
START=$(date -u +%FT%TZ)
echo "STOP_AT=$START"
sudo k3s kubectl -n team scale deploy/app --replicas=0
# wait for firing (rule for: 1m)
for i in $(seq 1 24); do
  if grep -q firing /home/ubuntu/monitor/notifications.log; then
    echo "GOT_FIRING"
    break
  fi
  sleep 5
done
cat /home/ubuntu/monitor/notifications.log || true
# restore
sudo k3s kubectl -n team scale deploy/app --replicas=2
sudo k3s kubectl -n team rollout status deploy/app --timeout=180s
# read old memo
ID=$(cat /home/ubuntu/.course/control-id)
IP=$(grep INGRESS_IP /home/ubuntu/monitor/.env | cut -d= -f2)
PASS=$(cat /home/ubuntu/.course/user-password)
sleep 5
TOKEN=$(curl -fsS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:$IP \
  -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  https://app.lab/api/auth/signin | jq -r .accessToken)
curl -sS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:$IP \
  -H "Authorization: Bearer $TOKEN" -w "\nOLD %{http_code}\n" "https://app.lab/api/memos/$ID" | tail -3
for i in $(seq 1 24); do
  if grep -q resolved /home/ubuntu/monitor/notifications.log; then
    echo "GOT_RESOLVED"
    break
  fi
  sleep 5
done
echo "=== notifications ==="
cat /home/ubuntu/monitor/notifications.log
END=$(date -u +%FT%TZ)
echo "END=$END"
curl -sS -G 'http://127.0.0.1:19190/api/v1/query' --data-urlencode 'query=sum_over_time(probe_success{job="blackbox",app="memos"}[5m])'
echo
echo SLO_OK
