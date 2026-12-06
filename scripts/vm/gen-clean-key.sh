#!/bin/bash
set -euo pipefail
install -d -m 700 /home/ubuntu/.ssh
if [[ ! -f /home/ubuntu/.ssh/id_ed25519 ]]; then
  ssh-keygen -t ed25519 -N '' -f /home/ubuntu/.ssh/id_ed25519
fi
cat /home/ubuntu/.ssh/id_ed25519.pub >> /home/ubuntu/.ssh/authorized_keys
chmod 600 /home/ubuntu/.ssh/authorized_keys /home/ubuntu/.ssh/id_ed25519
echo KEY_OK
