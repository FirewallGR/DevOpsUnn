#!/usr/bin/env bash
# Базовая подготовка основной ВМ: Docker, Go, Node, pnpm.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

sudo apt-get update
sudo apt-get install -y git curl openssl build-essential debhelper postgresql-client \
  ca-certificates jq uidmap dbus-user-session

if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://get.docker.com | sudo sh
fi
sudo usermod -aG docker "$USER" || true
sudo docker run --rm hello-world
sudo docker compose version

arch=$(dpkg --print-architecture)
if [[ $arch == amd64 ]]; then goarch=amd64; else goarch=arm64; fi
if ! command -v go >/dev/null 2>&1 || ! go version | grep -q 'go1.27.2'; then
  curl -fsSL "https://go.dev/dl/go1.27.2.linux-${goarch}.tar.gz" -o /tmp/go.tgz
  sudo rm -rf /usr/local/go
  sudo tar -C /usr/local -xzf /tmp/go.tgz
fi
grep -q '/usr/local/go/bin' ~/.profile || echo 'export PATH=/usr/local/go/bin:$PATH' >> ~/.profile
export PATH=/usr/local/go/bin:$PATH
go version

if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://deb.nodesource.com/setup_24.x | sudo -E bash -
  sudo apt-get install -y nodejs
fi
sudo npm install -g pnpm@11.0.1
node -v
pnpm -v

echo "bootstrap ok"
