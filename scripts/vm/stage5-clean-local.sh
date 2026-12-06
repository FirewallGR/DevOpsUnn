#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
if ! command -v ansible-playbook >/dev/null; then
  sudo apt-get update
  sudo apt-get install -y ansible
fi
SRC=/mnt/c/Users/sskam/Desktop/devops/ansible
WORKDIR=/home/ubuntu/course-ansible
mkdir -p "$WORKDIR"
cp -a "$SRC"/. "$WORKDIR"/
find "$WORKDIR" -type f -exec sed -i 's/\r$//' {} +
cd "$WORKDIR"
ansible-playbook -i inventory.local.ini site.yml --syntax-check
echo "=== first/local ==="
ansible-playbook -i inventory.local.ini site.yml --become --skip-tags proxy
echo "=== second/local ==="
ansible-playbook -i inventory.local.ini site.yml --become --skip-tags proxy
echo CLEAN_LOCAL_OK
