#!/bin/bash
set -u
echo "=== pods/svc/ing ==="
sudo k3s kubectl -n team get pods,svc,ingress,endpoints -o wide
echo "=== ingress yaml ==="
sudo k3s kubectl -n team get ingress -o yaml | head -80
echo "=== env ==="
cat /home/ubuntu/monitor/.env 2>/dev/null || true
echo "=== traefik svc ==="
sudo k3s kubectl -n kube-system get svc | grep -i traefik || true
echo "=== curl healthz via svc ==="
sudo k3s kubectl -n team get svc app -o jsonpath='{.spec.clusterIP}{"\n"}'
SVC=$(sudo k3s kubectl -n team get svc app -o jsonpath='{.spec.clusterIP}')
curl -sv --max-time 5 http://$SVC/healthz 2>&1 | tail -20
echo "=== curl via ingress IP ==="
IP=$(grep INGRESS_IP /home/ubuntu/monitor/.env | cut -d= -f2)
echo IP=$IP
curl -sv --max-time 8 --cacert /home/ubuntu/course-ca/ca.crt --resolve app.lab:443:$IP https://app.lab/healthz 2>&1 | tail -30
echo "=== curl http ingress ==="
curl -sv --max-time 8 --resolve app.lab:80:$IP http://app.lab/healthz 2>&1 | tail -20
echo "=== pod healthz ==="
POD=$(sudo k3s kubectl -n team get pods -l app.kubernetes.io/name=app -o jsonpath='{.items[0].metadata.name}')
echo POD=$POD
sudo k3s kubectl -n team exec "$POD" -- wget -qO- http://127.0.0.1:5230/healthz || sudo k3s kubectl -n team exec "$POD" -- wget -qO- http://127.0.0.1:80/healthz || true
echo
echo "=== pod ports ==="
sudo k3s kubectl -n team get pod "$POD" -o jsonpath='{.spec.containers[0].ports}{"\n"}{.spec.containers[0].readinessProbe}{"\n"}'
echo
echo DIAG_DONE
