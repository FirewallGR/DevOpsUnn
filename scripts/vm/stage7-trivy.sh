#!/bin/bash
set -euo pipefail
cd /home/ubuntu/course
mkdir -p /home/ubuntu/.course
IMG=$(sudo docker images --format '{{.Repository}}:{{.Tag}}' | grep '^course-app:v1$' | head -1)
if [[ -z ${IMG:-} ]]; then
  IMG=$(sudo docker images --format '{{.Repository}}:{{.Tag}}' | grep course-app | head -1)
fi
echo "SCAN_IMAGE=$IMG"
sudo docker images --digests | grep -E 'course-app|REPOSITORY'
trivy --version | head -3
# source scan (go.mod + lockfile)
set +e
trivy fs --scanners vuln --list-all-pkgs --severity HIGH,CRITICAL --format json --exit-code 42 \
  --include-dev-deps -o /home/ubuntu/.course/dependencies.json .
src_rc=$?
trivy image --scanners vuln --list-all-pkgs --severity HIGH,CRITICAL --format json --exit-code 42 \
  -o /home/ubuntu/.course/image.json "$IMG"
img_rc=$?
set -e
echo "SOURCE_RC=$src_rc IMAGE_RC=$img_rc"
trivy image --format cyclonedx -o /home/ubuntu/.course/sbom.cdx.json "$IMG"
PKG=golang.org/x/net
python3 - <<'PY'
import json, pathlib
p=pathlib.Path("/home/ubuntu/.course")
deps=json.loads((p/"dependencies.json").read_text())
img=json.loads((p/"image.json").read_text())
sbom=json.loads((p/"sbom.cdx.json").read_text())
pkg="golang.org/x/net"
def counts(doc):
    vulns=[v for r in doc.get("Results") or [] for v in (r.get("Vulnerabilities") or [])]
    return {"HIGH":sum(1 for v in vulns if v.get("Severity")=="HIGH"),
            "CRITICAL":sum(1 for v in vulns if v.get("Severity")=="CRITICAL")}
def has_pkg(doc):
    for r in doc.get("Results") or []:
        for x in r.get("Packages") or []:
            if (x.get("Name") or "").lower()==pkg:
                return True
    return False
print("DEPS", counts(deps), "HAS_NET", has_pkg(deps))
print("IMAGE", counts(img), "HAS_NET", has_pkg(img))
names=[(c.get("name") or "") for c in sbom.get("components") or []]
print("SBOM_HAS_NET", any(n.lower()==pkg for n in names))
print("TRIVY_DB", (img.get("Metadata") or {}).get("TrivyDataVersion") or img.get("CreatedAt") or "")
meta=img.get("Metadata") or {}
print("IMAGE_OS", meta.get("OS"))
print("IMAGE_ID", (meta.get("ImageID") or "")[:80])
PY
echo STAGE7_TRIVY_OK
