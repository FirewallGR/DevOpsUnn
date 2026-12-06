#!/bin/bash
set -euo pipefail
cd /home/ubuntu/course/ansible
cp -r /mnt/c/Users/sskam/Desktop/devops/ansible/. .
find . -type f -exec dos2unix -q {} +
install -d -m 700 /home/ubuntu/.ssh
test -f /home/ubuntu/.ssh/id_ed25519
ssh -p 2223 -o BatchMode=yes ubuntu@127.0.0.1 'echo ping-ok'
ansible-playbook -i inventory.ini site.yml --syntax-check
echo "=== first run ==="
ansible-playbook -i inventory.ini site.yml --become
echo "=== second run ==="
ansible-playbook -i inventory.ini site.yml --become
echo CLEAN_ANSIBLE_OK
