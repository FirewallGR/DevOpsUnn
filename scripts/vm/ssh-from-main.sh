#!/bin/bash
set -euo pipefail
ip -4 addr show eth0 | awk '/inet /{print "MAIN",$2}'
ssh -p 2223 -o BatchMode=yes -o ConnectTimeout=5 ubuntu@127.0.0.1 'echo LOOPBACK_OK' && exit 0
echo LOOPBACK_FAIL
CLEANIP=$(wsl.exe -d course-clean -u root -- ip -4 -o addr show eth0 | awk '{print $4}' | cut -d/ -f1 | tr -d '\r')
echo CLEANIP="$CLEANIP"
ssh -p 2223 -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new ubuntu@"$CLEANIP" 'echo VIA_ETH0_OK'
