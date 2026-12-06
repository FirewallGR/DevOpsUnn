#!/bin/bash
set -euo pipefail
IP=$(grep INGRESS_IP /home/ubuntu/monitor/.env | cut -d= -f2)
echo IP=$IP
sudo k3s kubectl -n team get pods,svc,ingress
curl -sS -D - -o /dev/null --resolve app.lab:80:$IP http://app.lab/healthz | head -15 || true
curl -sk -D - -o /tmp/hz.txt --resolve app.lab:443:$IP https://app.lab/healthz | head -20 || true
echo BODY=$(head -c 80 /tmp/hz.txt)
# probe via service
sudo k3s kubectl -n team run curl --image=curlimages/curl:8.5.0 --restart=Never --rm -i --timeout=40s -- \
  curl -sS http://app.team.svc.cluster.local/healthz || true
echo INGRESS_DEBUG
