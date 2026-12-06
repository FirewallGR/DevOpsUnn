#!/bin/bash
set -euo pipefail
cd /home/ubuntu/stand
grep -q 'app.lab' /etc/hosts || echo '127.0.0.1 app.lab' | sudo tee -a /etc/hosts >/dev/null
CA=/home/ubuntu/course-ca/ca.crt
PASS=$(cat /home/ubuntu/.course/user-password)
CONTROL=$(cat /home/ubuntu/.course/control-id)
curl_https() {
  curl --cacert "$CA" --resolve app.lab:443:127.0.0.1 "$@"
}

TOKEN=$(curl_https -fsS -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  https://app.lab/api/auth/signin | jq -r .accessToken)
test -n "$TOKEN" && test "$TOKEN" != null

ok=0
fail=0
: > /tmp/ids.tsv
for i in $(seq 1 8); do
  mark="course-load-$i"
  body=$(jq -nc --arg m "$mark" '{content:$m, visibility:"PRIVATE"}')
  resp=$(curl_https -sS -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
    --data "$body" https://app.lab/api/memos || true)
  id=$(echo "$resp" | jq -r '.name | sub("^memos/"; "")' 2>/dev/null || true)
  if [[ $id != "" && $id != null ]]; then
    printf '%s\t%s\n' "$id" "$mark" >> /tmp/ids.tsv
    ok=$((ok+1))
  else
    fail=$((fail+1))
  fi
done
echo "BEFORE_SWITCH ok=$ok fail=$fail"

sudo docker compose --profile upgrade up -d green
sleep 5
sudo docker compose exec proxy wget -qO- http://green:5230/healthz
echo
sudo sed -i 's#proxy_pass http://blue:5230#proxy_pass http://green:5230#' nginx/app.conf
sudo docker compose exec proxy nginx -t
sudo docker compose exec proxy nginx -s reload
sleep 2
sudo docker compose stop blue

echo "=== after upgrade image ==="
sudo docker inspect --format '{{.Config.Image}}' "$(sudo docker compose ps -q green)"
curl_https -fsS https://app.lab/healthz; echo
curl_https -sS -H "Authorization: Bearer $TOKEN" -w "\nCONTROL %{http_code}\n" \
  "https://app.lab/api/memos/$CONTROL" | tail -3

checked=0
while IFS=$'\t' read -r id mark; do
  got=$(curl_https -fsS -H "Authorization: Bearer $TOKEN" "https://app.lab/api/memos/$id" | jq -r .content)
  if [[ $got == "$mark" ]]; then checked=$((checked+1)); fi
done < /tmp/ids.tsv
echo "UPGRADE checked=$checked / $ok"

sudo docker compose start blue
sleep 4
sudo sed -i 's#proxy_pass http://green:5230#proxy_pass http://blue:5230#' nginx/app.conf
sudo docker compose exec proxy nginx -t
sudo docker compose exec proxy nginx -s reload
sleep 2
sudo docker compose stop green
echo "=== after rollback image ==="
sudo docker inspect --format '{{.Config.Image}}' "$(sudo docker compose ps -q blue)"
curl_https -sS -H "Authorization: Bearer $TOKEN" -w "\nCONTROL %{http_code}\n" \
  "https://app.lab/api/memos/$CONTROL" | tail -3
checked2=0
while IFS=$'\t' read -r id mark; do
  got=$(curl_https -fsS -H "Authorization: Bearer $TOKEN" "https://app.lab/api/memos/$id" | jq -r .content)
  if [[ $got == "$mark" ]]; then checked2=$((checked2+1)); fi
done < /tmp/ids.tsv
echo "ROLLBACK checked=$checked2 / $ok"
echo SWITCH_OK
