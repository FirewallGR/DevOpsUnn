#!/bin/bash
set -u
echo "=== ip ==="
ip -4 addr show | sed -n '1,80p'
echo "=== listen ==="
sudo ss -lntp | grep -E ':80|:443|:30311|:32610|:5230' || true
echo "=== svclb ==="
sudo k3s kubectl -n kube-system get pods,svc -o wide | head -40
echo "=== nodeports ==="
curl -sv --max-time 5 http://127.0.0.1:30311/healthz -H 'Host: app.lab' 2>&1 | tail -15
echo "--- https nodeport ---"
curl -skv --max-time 5 --resolve app.lab:32610:127.0.0.1 https://app.lab:32610/healthz 2>&1 | tail -20
echo "--- https wsl ip nodeport ---"
IP=$(ip -4 addr show eth0 | awk '/inet /{print $2}' | cut -d/ -f1)
echo ETH0=$IP
curl -skv --max-time 5 --resolve app.lab:443:$IP https://app.lab/healthz 2>&1 | tail -15
curl -sv --max-time 5 --resolve app.lab:80:$IP http://app.lab/healthz 2>&1 | tail -12
echo "--- localhost 80/443 ---"
curl -sv --max-time 3 http://127.0.0.1/healthz -H 'Host: app.lab' 2>&1 | tail -10
echo NET_DONE
