#!/usr/bin/env bash
# Установка пакета и запуск службы. Пароль роли app читается из ~/stand/.pg-app-password
set -euo pipefail
cd "${HOME}/course"
arch=$(dpkg --print-architecture)
deb="./course-app_1.0-1_${arch}.deb"
sudo apt-get install -y "./$deb"
dpkg -L course-app | head

pass=$(sudo cat "${HOME}/stand/.pg-app-password")
sudo install -m 600 /dev/null /etc/app/env
sudo tee /etc/app/env >/dev/null <<EOF
MEMOS_DRIVER=postgres
MEMOS_DSN=postgresql://app:${pass}@127.0.0.1:5432/app?sslmode=disable
EOF
sudo chmod 600 /etc/app/env
sudo chown root:root /etc/app/env
sudo systemctl enable --now course-app
systemctl is-active course-app
sudo journalctl -u course-app -b -n 15 --no-pager
