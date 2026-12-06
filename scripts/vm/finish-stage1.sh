#!/bin/bash
set -euo pipefail
pass=$(cat /home/ubuntu/stand/.pg-app-password)
sudo bash -c "printf 'MEMOS_DRIVER=postgres\nMEMOS_DSN=postgresql://app:%s@127.0.0.1:5432/app?sslmode=disable\n' '$pass' > /etc/app/env"
sudo chmod 600 /etc/app/env
export PGPASSWORD="$pass"
psql -h 127.0.0.1 -U app -d app -c 'SELECT current_user, current_database()'
unset PGPASSWORD
sudo systemctl enable --now course-app
sudo systemctl restart course-app
sleep 3
systemctl is-enabled course-app
systemctl is-active course-app
sudo journalctl -u course-app -b -n 25 --no-pager
pid=$(systemctl show course-app -p MainPID --value)
echo "PROCESS_USER=$(ps -o user= -p "$pid")"
cd /home/ubuntu/stand
sudo docker compose port db 5432
curl -fsS --max-time 5 http://127.0.0.1:5230/healthz
echo
echo FINISH_OK
