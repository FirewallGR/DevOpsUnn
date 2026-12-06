#!/bin/bash
set -euo pipefail
sudo helm --kubeconfig /etc/rancher/k3s/k3s.yaml upgrade app /tmp/chart -n team \
  --set-string "image=docker.io/library/course-app:v1" --wait --timeout 3m
sudo k3s kubectl -n team get pods -o jsonpath='{range .items[*]}{.metadata.name} {.status.phase} {.spec.containers[0].image}{"\n"}{end}'
sudo helm --kubeconfig /etc/rancher/k3s/k3s.yaml history app -n team
echo RELEASE_OK
