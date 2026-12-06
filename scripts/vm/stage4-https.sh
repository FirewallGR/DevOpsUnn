#!/bin/bash
set -euo pipefail
sudo docker inspect --format 'User={{.Config.User}}' app-test || true
cd /home/ubuntu/stand
sudo docker inspect --format 'User={{.Config.User}}' "$(sudo docker compose ps -q blue)"
time sudo docker stop -t 10 app-test || true
sudo docker wait app-test || true
sudo docker rm -f app-test || true

echo "=== redirect ==="
curl -sS -D - -o /dev/null --resolve app.lab:80:127.0.0.1 "http://app.lab/healthz" | head -12
echo "=== https healthz ==="
curl -fsS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:127.0.0.1 "https://app.lab/healthz"
echo

ID=$(cat /home/ubuntu/.course/control-id)
PASS=$(cat /home/ubuntu/.course/user-password)
TOKEN=$(curl -fsS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:127.0.0.1 \
  -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  https://app.lab/api/auth/signin | jq -r .accessToken)
echo "TOKEN_LEN=${#TOKEN}"
curl -sS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:127.0.0.1 \
  -H "Authorization: Bearer $TOKEN" -w "\nOLD_HTTPS %{http_code}\n" \
  "https://app.lab/api/memos/$ID" | tail -4
echo HTTPS_OK
