#!/bin/bash
set -euo pipefail
cd /home/ubuntu/course
deb="./course-app_1.0-1_amd64.deb"
dpkg-deb -I "$deb"
sudo apt-get install -y "./$deb"
echo "--- dpkg -L ---"
dpkg -L course-app | head -20
pass=$(sudo cat /home/ubuntu/stand/.pg-app-password)
sudo install -m 600 /dev/null /etc/app/env
sudo bash -c "cat > /etc/app/env <<EOF
MEMOS_DRIVER=postgres
MEMOS_DSN=postgresql://app:${pass}@127.0.0.1:5432/app?sslmode=disable
EOF"
sudo chmod 600 /etc/app/env
psql -h 127.0.0.1 -U app -d app -c 'SELECT current_user, current_database()' <<< "$(cat /home/ubuntu/stand/.pg-app-password)" || \
  PGPASSWORD="$(cat /home/ubuntu/stand/.pg-app-password)" psql -h 127.0.0.1 -U app -d app -c 'SELECT current_user, current_database()'
sudo systemctl enable --now course-app
sleep 2
systemctl is-enabled course-app
systemctl is-active course-app
sudo journalctl -u course-app -b -n 20 --no-pager
ps -o user= -p "$(systemctl show course-app -p MainPID --value)"
cd /home/ubuntu/stand && sudo docker compose port db 5432
curl -fsS --max-time 5 http://127.0.0.1:5230/healthz; echo
echo INSTALL_OK
