#!/bin/bash
set -u
OUT=/home/ubuntu/.course/evidence.txt
mkdir -p /home/ubuntu/.course
{
echo "===== HOST ====="
uname -a
echo "===== DEB ====="
ls -l /home/ubuntu/course/packaging/*.deb 2>/dev/null || ls -l /tmp/*.deb 2>/dev/null || true
dpkg -l course-app 2>/dev/null || true
echo "===== DOCKER IMAGES ====="
sudo docker images --digests | grep -E 'course-app|postgres|REPOSITORY' || true
echo "===== COMPOSE ====="
cd /home/ubuntu/stand && sudo docker compose ps || true
echo "===== BACKUPS ====="
sudo docker compose exec -T db pgbackrest --stanza=main info 2>/dev/null || true
ls -l /home/ubuntu/.course 2>/dev/null || true
echo "===== IDS ====="
cat /home/ubuntu/.course/control-id 2>/dev/null; echo
ls /home/ubuntu/.course/ 2>/dev/null
echo "===== HELM ====="
sudo k3s kubectl -n team get deploy,po,ing 2>/dev/null
sudo helm -n team history app 2>/dev/null || sudo k3s kubectl -n team get rs
echo "===== K3S ====="
sudo k3s --version | head -1
helm version --short 2>/dev/null
echo "===== RUNNER ====="
gitlab-runner --version 2>/dev/null | head -2
echo "===== GITLEAKS/TRIVY ====="
gitleaks version 2>/dev/null
trivy --version 2>/dev/null | head -2
echo "===== CERTS ====="
openssl x509 -in /home/ubuntu/course-ca/app.crt -noout -serial -dates 2>/dev/null || true
echo "===== MONITOR ====="
sudo docker compose -f /home/ubuntu/monitor/compose.yml ps 2>/dev/null || sudo docker ps --format '{{.Names}} {{.Status}}' | grep -E 'prom|graf|loki|alert|black' || true
echo "===== ANSIBLE ====="
ls /home/ubuntu/.course/ansible* 2>/dev/null
cat /home/ubuntu/.course/ansible-recap.txt 2>/dev/null || true
echo "===== STAGE LOGS ====="
ls /home/ubuntu/.course/*.log 2>/dev/null
} > "$OUT" 2>&1
echo wrote $OUT
wc -l "$OUT"
}