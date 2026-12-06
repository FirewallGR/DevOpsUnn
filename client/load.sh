#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck disable=SC1091
source ./api.sh
touch confirmed.tsv
while :; do
  if get_record "$CONTROL"; then
    jq -e '.content | contains("проверено")' "$reply" >/dev/null ||
      printf '%s GET неверное-поле %s\n' "$(date -u +%FT%TZ)" "$CONTROL" >> errors.log
  fi
  mark="course-$(uuidgen)"
  body=$(jq -nc --arg m "$mark" '{content:$m, visibility:"PRIVATE"}')
  if request POST /api/memos "$mark" -H 'Content-Type: application/json' --data "$body" &&
     id=$(jq -er '.name | capture("^memos/(?<id>[^/]+)$").id' "$reply"); then
    printf '%s\t%s\n' "$id" "$mark" >> confirmed.tsv
  else
    printf '%s POST без-подтверждения %s\n' "$(date -u +%FT%TZ)" "$mark" >> errors.log
  fi
  sleep 1
done
