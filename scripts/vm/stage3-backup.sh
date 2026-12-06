#!/usr/bin/env bash
set -euo pipefail
cd "${HOME}/stand"
cp -f "${HOME}/course/stand-templates/Dockerfile" .
cp -f "${HOME}/course/stand-templates/pgbackrest.conf" .
cp -f "${HOME}/course/stand-templates/compose.override.yaml" .

pgpath=$(sudo docker compose exec -T db psql -U postgres -Atc 'SHOW data_directory')
echo "data_directory=$pgpath"

sudo docker compose config -q
sudo docker compose up -d --build --wait db
sudo docker compose exec -u postgres db pgbackrest stanza-create
sudo docker compose exec -u postgres db pgbackrest --log-level-console=info check
echo "pgbackrest ready"
