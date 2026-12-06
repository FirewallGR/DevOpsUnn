#!/bin/bash
set -euo pipefail
sudo k3s kubectl -n team rollout restart deploy/app
sudo k3s kubectl -n team rollout status deploy/app --timeout=180s
sudo k3s kubectl -n team get pods
sudo k3s kubectl -n team logs -l app=app --tail=15
helm() { sudo helm --kubeconfig /etc/rancher/k3s/k3s.yaml "$@"; }
helm history app -n team
# readiness failure
helm upgrade app /tmp/chart -n team --set-string "image=docker.io/library/course-app:v2" --set readyPort=1 --wait --timeout 1m || true
sudo k3s kubectl -n team describe pods | grep -A3 'Readiness probe' | head -20
helm rollback app 1 -n team --wait --timeout 3m
helm history app -n team
sudo k3s kubectl -n team get pods -o wide
echo HELM_OK
