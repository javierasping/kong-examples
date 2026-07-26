#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ssl_dir="${script_dir}/ssl"

mkdir -p "$ssl_dir"

openssl req \
  -x509 \
  -nodes \
  -newkey rsa:4096 \
  -sha256 \
  -days 3650 \
  -keyout "${ssl_dir}/proxy.key" \
  -out "${ssl_dir}/proxy.crt" \
  -subj "/C=ES/ST=Sevilla/L=Dos Hermanas/O=Javier Cruces/OU=Kong Lab/CN=*.kong.javiercd.es" \
  -addext "subjectAltName=DNS:*.kong.javiercd.es,DNS:kong.javiercd.es"

chmod 600 "${ssl_dir}/proxy.key"
chmod 644 "${ssl_dir}/proxy.crt"

echo "Certificado y clave creados en ${ssl_dir}."

