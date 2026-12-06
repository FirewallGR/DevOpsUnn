#!/usr/bin/env bash
set -euo pipefail
cd "${HOME}/stand"
for _ in $(seq 1 40); do
  if sudo docker compose exec db pg_isready -h 127.0.0.1 -U postgres; then
    break
  fi
  sleep 2
done
sudo docker compose ps
sudo docker compose logs db --tail 15

app_pass_file="${HOME}/stand/.pg-app-password"
if [[ ! -f $app_pass_file ]]; then
  umask 077
  openssl rand -hex 24 > "$app_pass_file"
  chmod 600 "$app_pass_file"
  app_pass=$(cat "$app_pass_file")
  sudo docker compose exec -T db psql -U postgres <<SQL
CREATE ROLE app LOGIN PASSWORD '${app_pass}';
CREATE DATABASE app OWNER app;
SQL
fi
sudo docker compose exec -T db psql -U postgres -c '\du'
echo "db ready"
