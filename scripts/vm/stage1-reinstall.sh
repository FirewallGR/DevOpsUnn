#!/bin/bash
set -euo pipefail
ID=$(cat /home/ubuntu/.course/control-id)
echo "OLD_ID=$ID"
sudo install -m 600 /etc/app/env /root/course-app.env.saved

echo "=== apt remove ==="
sudo apt-get remove -y course-app
systemctl is-active course-app || true
test ! -e /usr/lib/course-app/start && echo "start removed"
test -e /etc/app/env && echo "env kept after remove"
ss -lntp | grep 5230 || echo "port 5230 free"

echo "=== apt purge ==="
sudo apt-get purge -y course-app
test ! -e /etc/app/env && echo "env gone after purge"
systemctl show course-app -p LoadState --value

echo "=== reinstall ==="
cd /home/ubuntu/course
sudo apt-get install -y ./course-app_1.0-1_amd64.deb
sudo install -m 600 /root/course-app.env.saved /etc/app/env
sudo systemctl enable --now course-app
sleep 3
systemctl is-active course-app
curl -fsS --max-time 5 http://127.0.0.1:5230/healthz; echo
curl -sS --max-time 5 -H @"/home/ubuntu/.course-api-header" -w "\nOLD_MEMO %{http_code}\n" "http://127.0.0.1:5230/api/memos/$ID" | tail -4

PASS=$(cat /home/ubuntu/.course/user-password)
TOKEN=$(curl -fsS --max-time 10 -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  http://127.0.0.1:5230/api/auth/signin | jq -r .accessToken)
NEW=$(curl -fsS --max-time 10 -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"content":"новая запись после переустановки","visibility":"PRIVATE"}' \
  http://127.0.0.1:5230/api/memos)
NEW_ID=$(echo "$NEW" | jq -r '.name | sub("^memos/"; "")')
echo "NEW_ID=$NEW_ID"
echo "$NEW_ID" > /home/ubuntu/.course/new-id
echo REINSTALL_OK
