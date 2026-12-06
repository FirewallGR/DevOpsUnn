#!/usr/bin/env bash
# PostgreSQL 18 для этапа 1. Пароли пишет в файлы с правами 600, не в Git.
set -euo pipefail
mkdir -p "${HOME}/stand"
cd "${HOME}/stand"
cp -f "${HOME}/course/stand-templates/compose.stage1.yaml" compose.yaml

if [[ ! -f .env ]]; then
  umask 077
  printf 'PG_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 24)" > .env
fi
sudo docker compose config -q
sudo docker compose up -d db
sudo docker compose exec db pg_isready -h 127.0.0.1 -U postgres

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
else
  echo "role app already provisioned"
fi

sudo docker compose exec -T db psql -U postgres -c '\du'
echo "db ready on 127.0.0.1:5432"
