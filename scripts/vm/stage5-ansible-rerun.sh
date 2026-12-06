#!/bin/bash
set -euo pipefail
cd /home/ubuntu/course/ansible
cp /mnt/c/Users/sskam/Desktop/devops/ansible/site.yml site.yml
dos2unix -q site.yml inventory.ini
ansible-playbook -i inventory.ini site.yml --syntax-check
ansible-playbook -i inventory.ini site.yml --become --tags bootstrap
echo "=== second run ==="
ansible-playbook -i inventory.ini site.yml --become --tags bootstrap
echo ANSIBLE_OK
