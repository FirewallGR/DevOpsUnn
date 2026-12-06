#!/bin/bash
set -euo pipefail
export PATH=/usr/local/go/bin:$PATH
cd /home/ubuntu/course
go mod vendor
cp /mnt/c/Users/sskam/Desktop/devops/Dockerfile ./Dockerfile
dos2unix -q Dockerfile
printf 'v1\n' > course-version
sudo docker build -t course-app:v1 .
printf 'v2\n' > course-version
sudo docker build -t course-app:v2 .
sudo docker inspect --format 'v1={{.Id}} user={{.Config.User}}' course-app:v1
sudo docker inspect --format 'v2={{.Id}} user={{.Config.User}}' course-app:v2
echo BUILD_OK
