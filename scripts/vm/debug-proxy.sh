#!/bin/bash
cd /home/ubuntu/stand
sudo docker compose ps
sudo docker compose logs proxy --tail 30
ss -lntp | grep -E '80|443' || true
curl -vk --resolve app.lab:443:127.0.0.1 https://127.0.0.1:443/healthz -H 'Host: app.lab' || true
curl -vk https://127.0.0.1/healthz -H 'Host: app.lab' --cacert /home/ubuntu/course-ca/ca.crt || true
curl -sS -D - -o /dev/null --resolve app.lab:80:127.0.0.1 http://app.lab/healthz | head -10 || true
