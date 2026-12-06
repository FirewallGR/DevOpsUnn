#!/bin/bash
set -euo pipefail
cd /home/ubuntu/course/web
pnpm install --frozen-lockfile
pnpm test
echo TESTS_OK
