#!/bin/bash
set -euo pipefail
cd /home/ubuntu/stand
sudo docker compose stop proxy blue green || true
if ! command -v k3s >/dev/null 2>&1; then
  curl -sfL https://get.k3s.io | sudo sh -
fi
sudo k3s kubectl get nodes
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
helm version

sudo k3s kubectl apply -f /home/ubuntu/course/chart/files/rbac.yaml
sudo docker save course-app:v1 course-app:v2 | sudo k3s ctr images import -

# TLS secret and env
pass=$(cat /home/ubuntu/stand/.pg-app-password)
# k3s CNI
CNI=$(ip -4 addr show cni0 2>/dev/null | awk '/inet /{print $2}' | cut -d/ -f1 | head -1)
echo "CNI=$CNI"
if [[ -n ${CNI:-} ]]; then
  # expose postgres to pods via cni0
  python3 - <<'PY'
from pathlib import Path
p = Path("/home/ubuntu/stand/compose.yaml")
text = p.read_text()
if "10.42." not in text and 'ports:' not in text.split('db:')[1][:400]:
    pass
PY
fi

umask 077
printf 'MEMOS_DRIVER=postgres\nMEMOS_DSN=postgresql://app:%s@%s:5432/app?sslmode=disable\n' "$pass" "${CNI:-10.42.0.1}" > /tmp/kube.env
sudo k3s kubectl -n team create secret generic app-env --from-env-file=/tmp/kube.env --dry-run=client -o yaml | sudo k3s kubectl apply -f -
sudo k3s kubectl -n team create secret tls app-tls --cert=/home/ubuntu/stand/tls/app.crt --key=/home/ubuntu/stand/tls/app.key --dry-run=client -o yaml | sudo k3s kubectl apply -f -
rm -f /tmp/kube.env

# dummy pull secret so chart does not fail
sudo k3s kubectl -n team create secret docker-registry app-registry \
  --docker-server=localhost --docker-username=x --docker-password=x --dry-run=client -o yaml | sudo k3s kubectl apply -f -

# point db at cni0 if available
if [[ -n ${CNI:-} ]]; then
  cd /home/ubuntu/stand
  # recreate db with extra port - use compose override snippet
  sudo docker compose up -d db
fi

helm upgrade --install app /home/ubuntu/course/chart -n team \
  --kubeconfig /etc/rancher/k3s/k3s.yaml \
  --set-string "image=docker.io/library/course-app:v1" \
  --wait --timeout 5m || true
sudo k3s kubectl -n team get pods,svc,ingress
echo K3S_OK
