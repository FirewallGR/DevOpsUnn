#!/bin/bash
set -euo pipefail
cd /home/ubuntu/stand
sudo docker compose port db 5432 || true
sudo docker compose up -d --wait db
sudo docker compose exec -T db bash -lc "grep -q '10.42.0.0/16' /var/lib/postgresql/18/docker/pg_hba.conf || echo 'host all all 10.42.0.0/16 md5' >> /var/lib/postgresql/18/docker/pg_hba.conf; psql -U postgres -c 'SELECT pg_reload_conf();'"
ss -lntp | grep 5432 || true
sudo k3s kubectl -n team logs -l app=app --tail=8
sudo k3s kubectl -n team rollout restart deploy/app
sudo k3s kubectl -n team rollout status deploy/app --timeout=180s
sudo k3s kubectl -n team get pods
IP=$(grep INGRESS_IP /home/ubuntu/monitor/.env | cut -d= -f2)
curl -fsS --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:$IP https://app.lab/healthz
echo
echo HEAL_OK
