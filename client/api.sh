#!/usr/bin/env bash
set -euo pipefail
umask 077
# CONTROL — короткий ID заметки этапа 1 (после memos/).
CONTROL="${CONTROL:-REPLACE_CONTROL_ID}"
log="${log:-requests.tsv}"
reply=$(mktemp)
trap 'rm -f "$reply"' EXIT
route=()
if [[ -n ${TUNNEL_PORT:-} ]]; then
  route=(--connect-to "app.lab:443:127.0.0.1:$TUNNEL_PORT")
fi

request() {
  local method=$1 path=$2 mark=$3 code rc=0
  shift 3
  code=$(curl -sS --max-time 5 --cacert ca.crt "${route[@]}" -H @"$HOME/.course-api-header" \
    -X "$method" -o "$reply" -w '%{http_code}' "$@" "https://app.lab$path") || rc=$?
  printf '%s\t%s\t%s\t%s\t%s\n' "$(date -u +%FT%TZ)" "$method" "$code" "$rc" "$mark" >> "$log"
  [[ $rc == 0 && $code == 2?? ]]
}

get_record() { request GET "/api/memos/$1" "$1"; }
