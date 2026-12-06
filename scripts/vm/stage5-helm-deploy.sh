#!/bin/bash
set -euo pipefail
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
sudo k3s kubectl get nodes
sudo k3s kubectl -n team get sa,secret
sudo k3s ctr images ls | grep course || true

# retag imported images if needed
sudo k3s ctr images ls -q | grep -i course || true

helm() { sudo helm --kubeconfig /etc/rancher/k3s/k3s.yaml "$@"; }

# copy chart from windows
rm -rf /tmp/chart
cp -a /home/ubuntu/course/chart /tmp/chart

helm lint /tmp/chart --set-string "image=docker.io/library/course-app:v1"
helm upgrade --install app /tmp/chart -n team \
  --set-string "image=docker.io/library/course-app:v1" \
  --wait --timeout 3m || true
sudo k3s kubectl -n team get pods,svc,ingress
sudo k3s kubectl -n team describe pods | tail -40

GOOD=$(helm history app -n team --max 5 2>/dev/null | awk 'NR==2{print $1}')
echo "GOOD=$GOOD"
# readiness failure
helm upgrade app /tmp/chart -n team --set-string "image=docker.io/library/course-app:v2" --set readyPort=1 --wait --timeout 1m || true
sudo k3s kubectl -n team get pods
sudo k3s kubectl -n team describe pods | grep -A2 'Readiness' | head -20
# rollback
helm rollback app 1 -n team --wait --timeout 3m || helm rollback app "$GOOD" -n team --wait --timeout 3m || true
helm history app -n team
sudo k3s kubectl -n team get pods -o jsonpath='{range .items[*]}{.metadata.name} {.status.phase} {.spec.containers[0].image}{"\n"}{end}'
echo HELM_OK
