#!/usr/bin/env bash
# Инициализация чистой ВМ course-clean: ubuntu, SSH :2223, systemd.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

cat >/etc/wsl.conf <<'EOF'
[boot]
systemd=true
[user]
default=ubuntu
[network]
generateHosts = true
generateResolvConf = true
EOF

apt-get update
apt-get install -y sudo openssh-server adduser ca-certificates python3 python3-apt ufw

if ! id ubuntu >/dev/null 2>&1; then
  adduser --disabled-password --gecos "Course" ubuntu
  usermod -aG sudo ubuntu
  echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' >/etc/sudoers.d/ubuntu
  chmod 440 /etc/sudoers.d/ubuntu
fi

install -d -m 700 -o ubuntu -g ubuntu /home/ubuntu/.ssh
if [[ -f /root/authorized_keys ]]; then
  cat /root/authorized_keys >/home/ubuntu/.ssh/authorized_keys
  chown ubuntu:ubuntu /home/ubuntu/.ssh/authorized_keys
  chmod 600 /home/ubuntu/.ssh/authorized_keys
fi

sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sed -i 's/^#\?KbdInteractiveAuthentication.*/KbdInteractiveAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#\?Port .*/Port 2223/' /etc/ssh/sshd_config
if ! grep -q '^Port 2223' /etc/ssh/sshd_config; then
  echo 'Port 2223' >>/etc/ssh/sshd_config
fi
mkdir -p /run/sshd
sshd -t
if command -v systemctl >/dev/null && systemctl is-system-running >/dev/null 2>&1; then
  systemctl enable --now ssh
else
  /usr/sbin/sshd
fi
echo CLEAN_INIT_OK
