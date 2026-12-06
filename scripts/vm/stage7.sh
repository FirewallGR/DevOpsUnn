#!/bin/bash
set -euo pipefail
# tools
if ! command -v gitleaks >/dev/null; then
  curl -fsSL https://github.com/gitleaks/gitleaks/releases/download/v8.24.3/gitleaks_8.24.3_linux_x64.tar.gz | sudo tar -xz -C /usr/local/bin gitleaks
fi
if ! command -v trivy >/dev/null; then
  curl -fsSL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sudo sh -s -- -b /usr/local/bin
fi
gitleaks version
trivy --version | head -3

check() { gitleaks stdin --redact --exit-code 42; }
set +e
printf 'TOKEN=ghp_%s\n' 'fe57355fda7f22b727e59f4a6d102b5b6a5f' | check; echo "FAKE_SECRET_RC=$?"
printf 'MODE=demo\n' | check; echo "CLEAN_RC=$?"
set -e

# PAT revoke
BASE_ARGS=(--cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:$(grep INGRESS_IP /home/ubuntu/monitor/.env | cut -d= -f2))
PASS=$(cat /home/ubuntu/.course/user-password)
ID=$(cat /home/ubuntu/.course/control-id)
TOKEN=$(curl -fsS "${BASE_ARGS[@]}" -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"course\",\"password\":\"$PASS\"}}" \
  https://app.lab/api/auth/signin | jq -r .accessToken)
NEWPAT=$(curl -fsS "${BASE_ARGS[@]}" -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"description":"course-pat-2"}' https://app.lab/api/users/course/personalAccessTokens)
echo "$NEWPAT" | jq '{name, token:(.token[:12])}'
NEW_TOKEN=$(echo "$NEWPAT" | jq -r .token)
OLD_HEADER=/home/ubuntu/.course-api-header
echo "=== before revoke ==="
curl -sS "${BASE_ARGS[@]}" -H @"$OLD_HEADER" -w "old HTTP %{http_code}\n" -o /tmp/old.json "https://app.lab/api/memos/$ID"
curl -sS "${BASE_ARGS[@]}" -H "Authorization: Bearer $NEW_TOKEN" -w "new HTTP %{http_code}\n" -o /tmp/new.json "https://app.lab/api/memos/$ID"
OLD_NAME=$(jq -r .name "$OLD_HEADER" 2>/dev/null || true)
# list tokens and delete first
LIST=$(curl -fsS "${BASE_ARGS[@]}" -H "Authorization: Bearer $TOKEN" https://app.lab/api/users/course/personalAccessTokens)
echo "$LIST" | jq .
NAME=$(echo "$LIST" | jq -r '.personalAccessTokens[0].name // .tokens[0].name // empty')
if [[ -n $NAME ]]; then
  curl -sS "${BASE_ARGS[@]}" -X DELETE -H "Authorization: Bearer $TOKEN" -w "DEL %{http_code}\n" "https://app.lab/api/$NAME"
fi
echo "=== after revoke ==="
curl -sS "${BASE_ARGS[@]}" -H @"$OLD_HEADER" -w "old HTTP %{http_code}\n" -o /tmp/old2.json "https://app.lab/api/memos/$ID"
curl -sS "${BASE_ARGS[@]}" -H "Authorization: Bearer $NEW_TOKEN" -w "new HTTP %{http_code}\n" -o /tmp/new2.json "https://app.lab/api/memos/$ID"

# TLS replace
cd /home/ubuntu/course-ca
umask 077
openssl req -new -newkey rsa:2048 -nodes -subj /CN=app.lab -keyout next.key -out next.csr
openssl x509 -req -in next.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 7 -extfile app.ext -out next.crt
openssl verify -x509_strict -verify_hostname app.lab -CAfile ca.crt next.crt
echo "OLD_CERT:"
openssl x509 -in /home/ubuntu/stand/tls/app.crt -noout -serial -dates
sudo k3s kubectl -n team create secret tls app-tls --cert=next.crt --key=next.key --dry-run=client -o yaml | sudo k3s kubectl apply -f -
sleep 3
echo "NEW_CERT:"
openssl x509 -in next.crt -noout -serial -dates
echo "PEER:"
echo | openssl s_client -connect 127.0.0.1:443 -servername app.lab -CAfile ca.crt 2>/dev/null | openssl x509 -noout -serial -dates || true
echo STAGE7_OK
