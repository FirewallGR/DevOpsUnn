#!/bin/bash
set -euo pipefail
BASE=http://127.0.0.1:5230
A_ID=XqZzRZwiQQhji5t9AexxR2
B_ID=Emgd6TyTp4FHL3AMRaU3Dk
LABEL=20261206-080528F
PASS=$(cat /home/ubuntu/.course/user-password)

sudo systemctl start course-app || true
cd /home/ubuntu/stand
sudo docker compose --profile restore stop db-restore || true
sudo docker compose --profile restore rm -f db-restore || true
sudo docker volume rm stand_restore-data stand_restore-repo || true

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
sleep 5
curl -fsS --max-time 8 "$BASE/healthz"; echo

TOKEN=$(curl -fsS -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  "$BASE/api/auth/signin" | jq -r .accessToken)

echo "=== A on restore ==="
curl -sS -H "Authorization: Bearer $TOKEN" -w "\nA_HTTP %{http_code}\n" "$BASE/api/memos/$A_ID" | tail -4
echo "=== B on restore (expect miss) ==="
curl -sS -H "Authorization: Bearer $TOKEN" -w "\nB_HTTP %{http_code}\n" "$BASE/api/memos/$B_ID" | tail -4

C=$(curl -fsS -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"content":"C после-restore","visibility":"PRIVATE"}' "$BASE/api/memos")
C_ID=$(echo "$C" | jq -r '.name | sub("^memos/"; "")')
END=$(date -u +%FT%TZ)
echo "C_ID=$C_ID START=$START END=$END"

sudo docker compose --profile restore exec -u postgres db-restore pgbackrest stanza-create || true
sudo docker compose --profile restore exec -u postgres db-restore pgbackrest --log-level-console=info check | tee /tmp/restore-check.log
sudo docker compose --profile restore exec -u postgres db-restore pgbackrest --type=full backup
sudo docker compose --profile restore exec -u postgres db-restore pgbackrest info | tee /tmp/restore-info.log

sudo systemctl stop course-app
sudo cp -p /root/course-env-before-restore /etc/app/env
sudo systemctl start course-app
sudo docker compose --profile restore stop db-restore
sleep 4
TOKEN=$(curl -fsS -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  "$BASE/api/auth/signin" | jq -r .accessToken)
echo "=== B on primary ==="
curl -sS -H "Authorization: Bearer $TOKEN" -w "\nB_PRIMARY %{http_code}\n" "$BASE/api/memos/$B_ID" | tail -4
printf '%s\n' "$A_ID" "$B_ID" "$C_ID" "$LABEL" "$START" "$END" > /home/ubuntu/.course/stage3.txt
echo STAGE3_OK
