#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
curl -fsSL https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.deb.sh -o /tmp/runner-repo.sh
sudo bash /tmp/runner-repo.sh
sudo env NO_DOCKER_PRUNE=1 apt-get install -y gitlab-runner
sudo usermod -aG docker gitlab-runner || true
sudo -iu gitlab-runner bash -lc 'node -v && pnpm -v' || true
echo RUNNER_PKG_OK
