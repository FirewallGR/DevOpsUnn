#!/usr/bin/env bash
set -euo pipefail
if ! command -v k3s >/dev/null 2>&1; then
  curl -sfL https://get.k3s.io | sudo sh -
fi
sudo k3s kubectl get nodes
sudo k3s kubectl apply -f "${HOME}/course/chart/files/rbac.yaml"

if ! command -v helm >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi
helm version
ip -4 addr show cni0 || true
echo "k3s ready"
