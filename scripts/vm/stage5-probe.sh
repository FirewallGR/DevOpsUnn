#!/bin/bash
sudo k3s kubectl -n team get pods,ingress
sudo k3s kubectl -n team describe pods | grep -E 'Readiness probe failed|Image:' | head -20
sudo k3s kubectl -n team get deploy app -o jsonpath='{.spec.replicas} {.spec.template.spec.containers[0].image}{"\n"}'
echo STAGE5_EVIDENCE
