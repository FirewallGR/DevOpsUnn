#!/bin/bash
set -euo pipefail
cd /home/ubuntu/monitor
sudo docker compose ps
sleep 5
curl -sS http://127.0.0.1:19190/-/ready || true
echo
curl -sS -G 'http://127.0.0.1:19190/api/v1/query' --data-urlencode 'query=probe_success{job="blackbox",app="memos"}'
echo
curl -fsS --cacert /home/ubuntu/monitor/blackbox/ca.crt --resolve app.lab:443:$(grep INGRESS_IP .env | cut -d= -f2) https://app.lab/healthz || true
echo
echo CHECK_OK
