#!/bin/bash
set -euo pipefail
cd /home/ubuntu/stand
pass=$(cat /home/ubuntu/stand/.pg-app-password)
admin=$(grep PG_ADMIN_PASSWORD .env | cut -d= -f2)

sudo systemctl stop course-app || true
sudo apt-get remove -y course-app || true

umask 077
cat > container.env <<EOF
MEMOS_DRIVER=postgres
MEMOS_DSN=postgresql://app:${pass}@db:5432/app?sslmode=disable
EOF
chmod 600 container.env

cat > .env <<EOF
PG_ADMIN_PASSWORD=${admin}
BLUE_REF=course-app:v1
GREEN_REF=course-app:v2
EOF
chmod 600 .env

cp -f /home/ubuntu/course/stand-templates/compose.yaml compose.yaml
# keep override for pgbackrest
mkdir -p nginx tls
cp -f /home/ubuntu/course/stand-templates/nginx/app.conf nginx/app.conf
install -m 644 /home/ubuntu/course-ca/app.crt tls/app.crt
install -m 600 /home/ubuntu/course-ca/app.key tls/app.key

sudo docker compose config -q
sudo docker compose up -d --force-recreate --wait db
sudo docker compose up -d --wait blue proxy
sudo docker compose exec proxy nginx -t

echo "=== test image uid/stop ==="
NET=$(sudo docker network ls --filter label=com.docker.compose.network=default --format '{{.Name}}' | head -1)
sudo docker rm -f app-test >/dev/null 2>&1 || true
sudo docker run -d --name app-test --network "$NET" --env-file container.env -p 127.0.0.1:18080:5230 course-app:v1
sleep 3
curl -fsS --max-time 5 http://127.0.0.1:18080/healthz; echo
sudo docker top app-test -eo uid,args
time sudo docker stop -t 10 app-test
echo "STOP_CODE=$(sudo docker wait app-test)"
sudo docker rm app-test

echo "=== HTTPS ==="
curl -sS -D - -o /dev/null --resolve app.lab:80:127.0.0.1 "http://app.lab/healthz" | head -8
curl -fsS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:127.0.0.1 "https://app.lab/healthz"
echo

ID=$(cat /home/ubuntu/.course/control-id)
PASS=$(cat /home/ubuntu/.course/user-password)
TOKEN=$(curl -fsS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:127.0.0.1 \
  -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  https://app.lab/api/auth/signin | jq -r .accessToken)
curl -sS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:127.0.0.1 \
  -H "Authorization: Bearer $TOKEN" -w "\nOLD_HTTPS %{http_code}\n" \
  "https://app.lab/api/memos/$ID" | tail -3

echo COMPOSE_OK
