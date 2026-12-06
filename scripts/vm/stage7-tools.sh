#!/usr/bin/env bash
set -euo pipefail
arch=$(dpkg --print-architecture)
case $arch in
  amd64) tarch=64bit; garch=x64 ;;
  arm64) tarch=ARM64; garch=arm64 ;;
  *) echo "unsupported arch $arch"; exit 1 ;;
esac

if ! command -v gitleaks >/dev/null 2>&1; then
  ver=$(curl -fsSL https://api.github.com/repos/gitleaks/gitleaks/releases/latest | jq -r .tag_name)
  curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/${ver}/gitleaks_${ver#v}_linux_${garch}.tar.gz" \
    | sudo tar -xz -C /usr/local/bin gitleaks
fi
gitleaks version

if ! command -v trivy >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh \
    | sudo sh -s -- -b /usr/local/bin
fi
trivy --version
echo "scan tools ready"
