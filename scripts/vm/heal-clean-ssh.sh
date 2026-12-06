#!/bin/bash
set -euo pipefail
install -d -m 0755 /run/sshd
# Ubuntu 24.04: socket activation fights Port 2223
systemctl disable --now ssh.socket 2>/dev/null || true
mkdir -p /etc/systemd/system/ssh.socket.d
cat >/etc/systemd/system/ssh.socket.d/override.conf <<'EOF'
[Socket]
ListenStream=
ListenStream=2223
EOF
# Keep sshd_config Port in sync
grep -q '^Port 2223' /etc/ssh/sshd_config || echo 'Port 2223' >>/etc/ssh/sshd_config
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sshd -t
systemctl daemon-reload || true
pkill sshd || true
sleep 1
if systemctl start ssh.service; then
  systemctl status ssh.service --no-pager | head -15
else
  /usr/sbin/sshd -p 2223
fi
ss -lntp | grep 2223 || true
echo HEAL_OK
