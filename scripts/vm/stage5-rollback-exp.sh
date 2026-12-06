#!/bin/bash
set -euo pipefail
helm() { sudo helm --kubeconfig /etc/rancher/k3s/k3s.yaml "$@"; }
k() { sudo k3s kubectl "$@"; }

helm upgrade app /tmp/chart -n team --set-string "image=docker.io/library/course-app:v1" --wait --timeout 3m
helm history app -n team
GOOD=$(helm history app -n team -o json | python3 -c 'import json,sys; h=json.load(sys.stdin); print([x["revision"] for x in h if x["status"]=="deployed"][-1])')
echo "GOOD=$GOOD"

# fail readiness
set +e
helm upgrade app /tmp/chart -n team --set-string "image=docker.io/library/course-app:v2" --set readyPort=1 --wait --timeout 1m
set -e
k -n team get pods
k -n team describe pods | grep -E 'Readiness probe|Warning' | head -20

helm rollback app "$GOOD" -n team --wait --timeout 3m
helm history app -n team
k -n team get pods -o jsonpath='{range .items[*]}{.metadata.name} {.status.phase} {.spec.containers[0].image}{"\n"}{end}'
echo HELM_OK
