#!/bin/bash
set -u
echo "===== docker images ====="
sudo docker images --digests
echo "===== helm ====="
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
sudo -E helm -n team history app 2>&1 | head -20
sudo k3s kubectl -n team get deploy app -o yaml | grep -E 'image:|replicas:|revision' | head -20
echo "===== stage3 ====="
cat /home/ubuntu/.course/stage3.txt
echo "===== ids ====="
echo CONTROL=$(cat /home/ubuntu/.course/control-id)
echo NEW=$(cat /home/ubuntu/.course/new-id)
echo "===== deb ====="
find /home/ubuntu /mnt/c/Users/sskam/Desktop/devops -name 'course-app*.deb' 2>/dev/null | head
echo "===== systemd journal snippet ====="
journalctl -u course-app -n 15 --no-pager 2>/dev/null || true
echo "===== process user ====="
ps -o user,pid,cmd -C memos 2>/dev/null || true
echo "===== ansible ====="
ls /home/ubuntu/course/ansible 2>/dev/null
ansible --version 2>/dev/null | head -1
echo "===== runner ====="
gitlab-runner --version 2>/dev/null | head -2
echo "===== pg listen ====="
ss -lntp | grep 5432 || true
sudo docker compose -f /home/ubuntu/stand/compose.yaml exec -T db ss -lntp 2>/dev/null | grep 5432 || true
echo "===== monitor ====="
sudo docker ps --format '{{.Names}} {{.Status}} {{.Image}}'
echo "===== gitleaks versions ====="
gitleaks version
trivy --version | head -2
echo LIVE_DONE
