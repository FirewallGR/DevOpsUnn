#!/bin/bash
set -euo pipefail
cd /home/ubuntu/stand
sudo docker compose up -d --wait db
sudo docker compose exec -T db bash -lc "grep -q '10.42.0.0/16' /var/lib/postgresql/18/docker/pg_hba.conf || echo 'host all all 10.42.0.0/16 md5' >> /var/lib/postgresql/18/docker/pg_hba.conf; psql -U postgres -c 'SELECT pg_reload_conf();'"
sudo k3s kubectl -n team rollout status deploy/app --timeout=180s

# svclb не поднимает 80/443 в WSL — HTTPS через NodePort Traefik
NP=32610
CA=/home/ubuntu/course-ca/ca.crt
BASE=(--cacert "$CA" --resolve "app.lab:${NP}:127.0.0.1")
URL="https://app.lab:${NP}"

curl -fsS "${BASE[@]}" "${URL}/healthz"
echo

PASS=$(cat /home/ubuntu/.course/user-password)
ID=$(cat /home/ubuntu/.course/control-id)
TOKEN=$(curl -fsS "${BASE[@]}" -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  "${URL}/api/auth/signin" | jq -r .accessToken)

NEWPAT=$(curl -fsS "${BASE[@]}" -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"description":"course-pat-2"}' "${URL}/api/users/course/personalAccessTokens")
NEW_TOKEN=$(echo "$NEWPAT" | jq -r .token)
echo "NEW_PREFIX=${NEW_TOKEN:0:12}"
echo "$NEWPAT" | jq '{name, description, token:(.token[:12]+"...")}'

echo "=== before revoke ==="
curl -sS "${BASE[@]}" -H @"/home/ubuntu/.course-api-header" -w "old HTTP %{http_code}\n" -o /tmp/old.json "${URL}/api/memos/${ID}"
curl -sS "${BASE[@]}" -H "Authorization: Bearer $NEW_TOKEN" -w "new HTTP %{http_code}\n" -o /tmp/new.json "${URL}/api/memos/${ID}"

LIST=$(curl -fsS "${BASE[@]}" -H "Authorization: Bearer $TOKEN" "${URL}/api/users/course/personalAccessTokens")
echo "$LIST" | jq .
# revoke the oldest token (the one stored in .course-api-header)
OLD_BEARER=$(sed -n 's/^Authorization: Bearer //p' /home/ubuntu/.course-api-header | tr -d '\r')
# delete first listed token that is NOT the new one
mapfile -t NAMES < <(echo "$LIST" | jq -r '.personalAccessTokens[]?.name // empty')
for NAME in "${NAMES[@]}"; do
  DESC=$(echo "$LIST" | jq -r --arg n "$NAME" '.personalAccessTokens[] | select(.name==$n) | .description')
  echo "TOKEN_ENTRY $NAME desc=$DESC"
done
# Prefer deleting token that is NOT course-pat-2
DEL_NAME=$(echo "$LIST" | jq -r '[.personalAccessTokens[] | select(.description!="course-pat-2")][0].name // empty')
if [[ -z $DEL_NAME ]]; then
  DEL_NAME=$(echo "$LIST" | jq -r '.personalAccessTokens[0].name // empty')
fi
echo "DEL_NAME=$DEL_NAME"
if [[ -n $DEL_NAME ]]; then
  curl -sS "${BASE[@]}" -X DELETE -H "Authorization: Bearer $TOKEN" -w "DEL %{http_code}\n" -o /dev/null "${URL}/api/${DEL_NAME}"
fi

echo "=== after revoke ==="
curl -sS "${BASE[@]}" -H @"/home/ubuntu/.course-api-header" -w "old HTTP %{http_code}\n" -o /tmp/old2.json "${URL}/api/memos/${ID}"
curl -sS "${BASE[@]}" -H "Authorization: Bearer $NEW_TOKEN" -w "new HTTP %{http_code}\n" -o /tmp/new2.json "${URL}/api/memos/${ID}"
head -c 120 /tmp/old2.json; echo
head -c 120 /tmp/new2.json; echo

cd /home/ubuntu/course-ca
umask 077
openssl req -new -newkey rsa:2048 -nodes -subj /CN=app.lab -keyout next.key -out next.csr
openssl x509 -req -in next.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 7 -extfile app.ext -out next.crt
openssl verify -x509_strict -verify_hostname app.lab -CAfile ca.crt next.crt
echo OLD_SERIAL=$(openssl x509 -in app.crt -noout -serial)
echo NEW_SERIAL=$(openssl x509 -in next.crt -noout -serial)
echo OLD_DATES
openssl x509 -in app.crt -noout -dates
echo NEW_DATES
openssl x509 -in next.crt -noout -dates
sudo k3s kubectl -n team create secret tls app-tls --cert=next.crt --key=next.key --dry-run=client -o yaml | sudo k3s kubectl apply -f -
sleep 4
echo PEER_AFTER
echo | openssl s_client -connect 127.0.0.1:${NP} -servername app.lab -CAfile ca.crt 2>/dev/null | openssl x509 -noout -serial -dates
echo STAGE7_REST_OK
