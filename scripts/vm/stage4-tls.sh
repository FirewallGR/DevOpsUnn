#!/usr/bin/env bash
set -euo pipefail
umask 077
mkdir -p -m 700 "${HOME}/course-ca"
cd "${HOME}/course-ca"
if [[ ! -f ca.crt ]]; then
  openssl req -new -x509 -newkey rsa:2048 -nodes -days 365 -subj /CN=Course-CA \
    -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' \
    -keyout ca.key -out ca.crt
fi
openssl req -new -newkey rsa:2048 -nodes -subj /CN=app.lab -keyout app.key -out app.csr
printf '%s\n' 'subjectAltName=DNS:app.lab' 'basicConstraints=critical,CA:FALSE' \
  'extendedKeyUsage=serverAuth' 'keyUsage=critical,digitalSignature,keyEncipherment' \
  'subjectKeyIdentifier=hash' 'authorityKeyIdentifier=keyid,issuer' > app.ext
openssl x509 -req -in app.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -days 30 -extfile app.ext -out app.crt
openssl verify -x509_strict -verify_hostname app.lab -CAfile ca.crt app.crt

mkdir -p "${HOME}/stand/tls" "${HOME}/stand/nginx"
install -m 644 app.crt "${HOME}/stand/tls/app.crt"
install -m 600 app.key "${HOME}/stand/tls/app.key"
cp -f "${HOME}/course/stand-templates/nginx/app.conf" "${HOME}/stand/nginx/app.conf"
echo "tls ready"
