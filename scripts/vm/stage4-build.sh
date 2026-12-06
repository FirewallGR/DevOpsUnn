#!/bin/bash
set -euo pipefail
export PATH=/usr/local/go/bin:$PATH
cd /home/ubuntu/course
printf 'v1\n' > course-version
sudo docker build -t course-app:v1 --label org.opencontainers.image.revision=v1 .
V1=$(sudo docker inspect --format '{{.Id}}' course-app:v1)
echo "V1_ID=$V1"
printf 'v2\n' > course-version
sudo docker build -t course-app:v2 --label org.opencontainers.image.revision=v2 .
V2=$(sudo docker inspect --format '{{.Id}}' course-app:v2)
echo "V2_ID=$V2"
sudo docker inspect --format 'UID_HINT={{.Config.User}}' course-app:v1
echo BUILD_OK
