#!/usr/bin/env bash
set -euo pipefail
export TRIVY_USERNAME="$CI_REGISTRY_USER" TRIVY_PASSWORD="$CI_REGISTRY_PASSWORD"
printf 'commit=%s image=%s platform=%s\n' "$CI_COMMIT_SHA" "$REF" "$PLATFORM"
scan=(--scanners vuln --list-all-pkgs --severity HIGH,CRITICAL --format json --exit-code 42)
image=(--image-src remote --platform "$PLATFORM" --detection-priority comprehensive)
src_rc=0
img_rc=0
trivy fs "${scan[@]}" --include-dev-deps -o dependencies.json . || src_rc=$?
trivy image "${image[@]}" "${scan[@]}" -o image.json "$REF" || img_rc=$?
printf 'source=%s image=%s\n' "$src_rc" "$img_rc"
[[ $src_rc == 0 || $src_rc == 42 ]] && [[ $img_rc == 0 || $img_rc == 42 ]] || exit 1
trivy image "${image[@]}" --format cyclonedx -o sbom.cdx.json "$REF"

PKG=golang.org/x/net
for target in go.mod web/pnpm-lock.yaml; do
  jq -er --arg t "$target" 'first(.Results[]? | select(.Target==$t) | .Packages[]?.Name)' dependencies.json
done
jq -e --arg p "$PKG" 'any(.Results[]?.Packages[]?; (.Name|ascii_downcase)==$p)' image.json
jq -er --arg p "$PKG" 'first(.components[]?.name | select(ascii_downcase==$p))' sbom.cdx.json
jq '[.Results[]?.Vulnerabilities[]?] | {HIGH:map(select(.Severity=="HIGH"))|length,
CRITICAL:map(select(.Severity=="CRITICAL"))|length}' dependencies.json image.json
if (( src_rc == 42 || img_rc == 42 )); then exit 42; fi
