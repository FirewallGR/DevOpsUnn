#!/bin/bash
set -euo pipefail
umask 077
BASE=http://127.0.0.1:5230
PASS=CourseApp-ChangeMe-26
USER=course
mkdir -p /home/ubuntu/.course
printf '%s\n' "$PASS" > /home/ubuntu/.course/user-password
chmod 600 /home/ubuntu/.course/user-password

curl -fsS --max-time 10 -H 'Content-Type: application/json' \
  -d "{\"username\":\"$USER\",\"password\":\"$PASS\",\"email\":\"course@lab.local\"}" \
  "$BASE/api/users" > /tmp/user.json
echo "USER_ROLE=$(jq -r .role /tmp/user.json)"

curl -fsS --max-time 10 -H 'Content-Type: application/json' \
  -d "{\"passwordCredentials\":{\"username\":\"$USER\",\"password\":\"$PASS\"}}" \
  "$BASE/api/auth/signin" > /tmp/signin.json
TOKEN=$(jq -r .accessToken /tmp/signin.json)
test -n "$TOKEN" && test "$TOKEN" != null

curl -fsS --max-time 10 -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"content":"контрольная заметка","visibility":"PRIVATE"}' \
  "$BASE/api/memos" > /tmp/memo.json
NAME=$(jq -r .name /tmp/memo.json)
ID=${NAME#memos/}
echo "MEMO_ID=$ID"

curl -fsS --max-time 10 -X PATCH -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"content":"контрольная заметка\nпроверено"}' \
  "$BASE/api/memos/$ID?updateMask=content" > /tmp/memo2.json
jq -r .content /tmp/memo2.json

curl -fsS --max-time 10 -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"description":"course-pat-1"}' \
  "$BASE/api/users/$USER/personalAccessTokens" > /tmp/pat.json
PAT=$(jq -r '.token // .personalAccessToken.token // .accessToken // empty' /tmp/pat.json)
if [[ -z $PAT ]]; then
  jq . /tmp/pat.json
  PAT=$(jq -r '.. | strings? | select(startswith("memos_pat_") or startswith("eyJ"))' /tmp/pat.json | head -1)
fi
echo "PAT_PREFIX=${PAT:0:12}"
printf 'Authorization: Bearer %s\n' "$PAT" > /home/ubuntu/.course-api-header
printf '%s\n' "$ID" > /home/ubuntu/.course/control-id
chmod 600 /home/ubuntu/.course-api-header /home/ubuntu/.course/control-id
curl -sS --max-time 5 -H @"/home/ubuntu/.course-api-header" -w '\nHTTP %{http_code}\n' "$BASE/api/memos/$ID"
echo SEED_OK
