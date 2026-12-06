#!/bin/bash
set -euo pipefail
INGRESS_IP=$(sudo k3s kubectl -n team get ingress app -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
test -n "$INGRESS_IP"
echo "INGRESS_IP=$INGRESS_IP"
mkdir -p /home/ubuntu/monitor
rsync -a --delete /home/ubuntu/course/monitor/ /home/ubuntu/monitor/
install -m 644 /home/ubuntu/course-ca/ca.crt /home/ubuntu/monitor/blackbox/ca.crt
umask 077
cat > /home/ubuntu/monitor/.env <<EOF
INGRESS_IP=${INGRESS_IP}
GRAFANA_PASSWORD=course-grafana
EOF
chmod 600 /home/ubuntu/monitor/.env
# dummy token files so prometheus starts
install -m 644 /var/lib/rancher/k3s/server/tls/server-ca.crt /home/ubuntu/monitor/prom/kubelet-ca.crt || true
echo unused | sudo tee /home/ubuntu/monitor/prom/token >/dev/null
sudo chmod 640 /home/ubuntu/monitor/prom/token
sudo chown root:65534 /home/ubuntu/monitor/prom/token || true
chmod 755 /home/ubuntu/monitor /home/ubuntu/monitor/blackbox /home/ubuntu/monitor/prom /home/ubuntu/monitor/am /home/ubuntu/monitor/loki /home/ubuntu/monitor/alloy
chmod 644 /home/ubuntu/monitor/blackbox/config.yml /home/ubuntu/monitor/blackbox/ca.crt /home/ubuntu/monitor/prom/prometheus.yml /home/ubuntu/monitor/prom/rules.yml /home/ubuntu/monitor/am/config.yml

# simplify prometheus: only blackbox, so it starts without cadvisor auth
cat > /home/ubuntu/monitor/prom/prometheus.yml <<EOF
global: {scrape_interval: 5s, evaluation_interval: 5s}
rule_files: [/config/rules.yml]
alerting:
  alertmanagers:
    - static_configs: [{targets: ['127.0.0.1:19093']}]
scrape_configs:
  - job_name: blackbox
    metrics_path: /probe
    params:
      module: [https_ready]
      target: ['https://app.lab/healthz']
    static_configs:
      - targets: ['127.0.0.1:19115']
        labels: {app: memos}
EOF

cd /home/ubuntu/monitor
sudo docker compose config --no-interpolate | grep -A6 'blackbox:' | head -20
sudo docker compose up -d
sleep 8
curl -fsS 'http://127.0.0.1:19190/api/v1/query?query=probe_success{job="blackbox",app="memos"}' | tee /tmp/probe.json
echo
echo MONITOR_UP
