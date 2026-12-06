#!/bin/bash
set -euo pipefail
sudo k3s kubectl -n team logs deploy/app --tail=40 || sudo k3s kubectl -n team logs -l app=app --tail=40
echo "=== compose ports ==="
cd /home/ubuntu/stand
sudo docker compose port db 5432 || true
# publish db on cni0
python3 - <<'PY'
from pathlib import Path
p = Path("/home/ubuntu/stand/compose.yaml")
text = p.read_text()
if "10.42.0.1:5432" not in text:
    text = text.replace(
        'volumes: ["pgdata:/var/lib/postgresql"]',
        'ports: ["10.42.0.1:5432:5432"]\n    volumes: ["pgdata:/var/lib/postgresql"]',
        1,
    )
    p.write_text(text)
    print("patched compose.yaml")
else:
    print("already patched")
PY
sudo docker compose up -d --force-recreate --wait db
sudo docker compose exec -T db bash -lc "echo \"host app app 10.42.0.0/16 md5\" >> /var/lib/postgresql/18/docker/pg_hba.conf; psql -U postgres -c 'SELECT pg_reload_conf();'"
sudo docker compose exec -T db psql -U postgres -c "SELECT current_setting('listen_addresses');"
echo FIX_DB_OK
