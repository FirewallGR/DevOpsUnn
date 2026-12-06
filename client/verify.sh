#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck disable=SC1091
source ./api.sh
phase=${1:?Укажите upgrade или rollback}
log="verify-$phase-requests.tsv"
cp confirmed.tsv "ids-$phase.tsv"
while IFS=$'\t' read -r id mark; do
  if get_record "$id" && jq -e --arg m "$mark" '.content == $m' "$reply" >/dev/null; then
    result=OK
  else
    result=FAIL
  fi
  printf '%s\t%s\t%s\n' "$id" "$mark" "$result"
done < "ids-$phase.tsv" > "checked-$phase.tsv"
awk '{n++; if ($NF=="OK") ok++} END {print n+0, ok+0; exit !(n && n==ok)}' "checked-$phase.tsv"
