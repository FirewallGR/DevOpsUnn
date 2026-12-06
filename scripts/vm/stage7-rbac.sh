#!/bin/bash
set -euo pipefail
sudo k3s kubectl apply -f /home/ubuntu/course/chart/files/rbac.yaml
echo "=== can-i deployer ==="
sudo k3s kubectl -n team auth can-i patch deployments --as=system:serviceaccount:team:deployer
echo "=== can-i secrets default ==="
sudo k3s kubectl -n default auth can-i get secrets --as=system:serviceaccount:team:deployer
echo "=== can-i clusterroles ==="
sudo k3s kubectl auth can-i update clusterroles --as=system:serviceaccount:team:deployer
echo RBAC_OK
