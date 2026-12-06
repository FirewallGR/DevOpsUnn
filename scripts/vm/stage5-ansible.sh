#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update
sudo apt-get install -y ansible
cd /home/ubuntu/course/ansible
cat > inventory.ini <<'EOF'
[stand]
project ansible_host=127.0.0.1 ansible_connection=local ansible_user=ubuntu
EOF
# stand_dir on this host is /home/ubuntu/stand
sed -i 's#stand_dir: /home/ubuntu/stand#stand_dir: /home/ubuntu/stand#' site.yml
ansible-playbook -i inventory.ini site.yml --syntax-check
ansible-playbook -i inventory.ini site.yml --become --tags bootstrap
echo "=== second run ==="
ansible-playbook -i inventory.ini site.yml --become --tags bootstrap
echo ANSIBLE_OK
