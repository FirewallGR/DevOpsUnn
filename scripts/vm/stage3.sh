#!/bin/bash
set -euo pipefail
BASE=http://127.0.0.1:5230
AUTH=/home/ubuntu/.course-api-header
cd /home/ubuntu/stand
cp -f /home/ubuntu/course/stand-templates/Dockerfile .
cp -f /home/ubuntu/course/stand-templates/pgbackrest.conf .
cp -f /home/ubuntu/course/stand-templates/compose.override.yaml .
# keep stage1 compose.yaml (db + port) for now; override adds pgbackrest
sudo docker compose config -q
sudo docker compose up -d --build --wait db
sudo docker compose exec -u postgres db pgbackrest stanza-create || true
sudo docker compose exec -u postgres db pgbackrest --log-level-console=info check | tee /tmp/pgbackrest-check.log

echo "=== record A ==="
PASS=$(cat /home/ubuntu/.course/user-password)
TOKEN=$(curl -fsS -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  "$BASE/api/auth/signin" | jq -r .accessToken)
A=$(curl -fsS -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"content":"A до-копии","visibility":"PRIVATE"}' "$BASE/api/memos")
A_ID=$(echo "$A" | jq -r '.name | sub("^memos/"; "")')
echo "A_ID=$A_ID"

echo "=== two full backups ==="
sudo docker compose exec -u postgres db pgbackrest --type=full backup
sleep 2
sudo docker compose exec -u postgres db pgbackrest --type=full backup
sudo docker compose exec -e TZ=UTC -u postgres db pgbackrest info | tee /tmp/pgbackrest-info.log
LABEL=$(sudo docker compose exec -T -e TZ=UTC -u postgres db pgbackrest info \
  | awk '/full backup:/{print $3}' | tail -1)
echo "LABEL=$LABEL"

echo "=== record B ==="
B=$(curl -fsS -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"content":"B после-копии","visibility":"PRIVATE"}' "$BASE/api/memos")
B_ID=$(echo "$B" | jq -r '.name | sub("^memos/"; "")')
echo "B_ID=$B_ID"

echo "=== restore ==="
START=$(date -u +%FT%TZ)
sudo systemctl stop course-app
sudo docker compose --profile restore run --rm --no-deps -u postgres db-restore \
  install -d -m 700 /var/lib/postgresql/18/docker
sudo docker compose --profile restore run --rm --no-deps -u postgres db-restore \
  pgbackrest --repo1-path=/mnt/source --set="$LABEL" \
  --type=immediate --target-action=promote restore
sudo docker compose --profile restore up -d --wait db-restore

sudo cp -p /etc/app/env /root/course-env-before-restore
sudo sed -i 's/:5432/:5433/' /etc/app/env
sudo systemctl start course-app
sleep 4
curl -fsS --max-time 5 "$BASE/healthz"; echo

echo "=== A on restore ==="
curl -sS -H "Authorization: Bearer $TOKEN" -w "\nA_HTTP %{http_code}\n" "$BASE/api/memos/$A_ID" | tail -3
echo "=== B on restore (expect miss) ==="
curl -sS -H "Authorization: Bearer $TOKEN" -w "\nB_HTTP %{http_code}\n" "$BASE/api/memos/$B_ID" | tail -3

C=$(curl -fsS -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"content":"C после-restore","visibility":"PRIVATE"}' "$BASE/api/memos")
C_ID=$(echo "$C" | jq -r '.name | sub("^memos/"; "")')
END=$(date -u +%FT%TZ)
echo "C_ID=$C_ID START=$START END=$END"

sudo docker compose exec -u postgres db-restore pgbackrest stanza-create || true
sudo docker compose exec -u postgres db-restore pgbackrest --log-level-console=info check | tee /tmp/restore-check.log
sudo docker compose exec -u postgres db-restore pgbackrest --type=full backup
sudo docker compose exec -u postgres db-restore pgbackrest info | tee /tmp/restore-info.log

sudo systemctl stop course-app
sudo cp -p /root/course-env-before-restore /etc/app/env
sudo systemctl start course-app
sudo docker compose stop db-restore
sleep 3
echo "=== B on primary ==="
curl -sS -H "Authorization: Bearer $TOKEN" -w "\nB_PRIMARY %{http_code}\n" "$BASE/api/memos/$B_ID" | tail -3
printf '%s\n' "$A_ID" "$B_ID" "$C_ID" "$LABEL" "$START" "$END" > /home/ubuntu/.course/stage3.txt
echo STAGE3_OK
