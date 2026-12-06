#!/bin/bash
set -euo pipefail
# Keep only real SSH public keys
grep -E '^(ssh-ed25519|ssh-rsa|ecdsa-sha2-)' /root/authorized_keys | sort -u > /tmp/keys
install -d -m 700 -o ubuntu -g ubuntu /home/ubuntu/.ssh
install -m 600 -o ubuntu -g ubuntu /tmp/keys /home/ubuntu/.ssh/authorized_keys
echo KEYS:
cat /home/ubuntu/.ssh/authorized_keys
# Ubuntu 24.04 uses ssh.socket on :22 — force classic sshd on 2223
mkdir -p /run/sshd
if command -v systemctl >/dev/null && systemctl is-system-running >/dev/null 2>&1; then
  systemctl disable --now ssh.socket || true
  systemctl enable ssh.service || true
  systemctl restart ssh.service
else
  pkill sshd || true
  /usr/sbin/sshd -p 2223
fi
ss -lntp | grep ssh || netstat -lntp | grep ssh || true
echo SSH_OK
