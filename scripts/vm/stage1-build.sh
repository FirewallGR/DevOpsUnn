#!/usr/bin/env bash
# Сборка бинарника Memos и пакета .deb. Запускать в ~/course.
set -euo pipefail
export PATH=/usr/local/go/bin:$PATH
cd "${HOME}/course"

sudo npm install -g pnpm@11.0.1
(cd web && pnpm install --frozen-lockfile && pnpm release)
go build -ldflags='-s -w -X github.com/usememos/memos/internal/version.Version=26.11.0' \
  -o packaging/payload/memos ./cmd/memos
chmod +x packaging/payload/start packaging/debian/rules
touch packaging/env

id app >/dev/null 2>&1 || sudo adduser --system --group app
cd packaging
dpkg-buildpackage -b -us -uc
cd ..
arch=$(dpkg --print-architecture)
deb="./course-app_1.0-1_${arch}.deb"
dpkg-deb -I "$deb"
echo "DEB=$deb"
