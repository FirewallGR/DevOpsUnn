#!/bin/bash
set -euo pipefail
ssh -o BatchMode=yes -o StrictHostKeyChecking=no \
  -o ProxyCommand="wsl.exe -d course-clean -u root -- /usr/sbin/sshd -i" \
  ubuntu@localhost 'echo PROXY_OK; hostname; id; docker version --format "{{.Server.Version}}" 2>/dev/null || echo NO_DOCKER_SERVER'
echo DONE
