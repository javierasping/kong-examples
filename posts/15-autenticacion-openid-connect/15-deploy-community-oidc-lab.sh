#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

sudo kubectl get gateway kong -n kong
sudo kubectl apply -f "${script_dir}/15-openid-connect-secrets.yaml"

echo 'Validando que el plugin comunitario kong-openid-connect está cargado...'
sudo kubectl apply \
  --dry-run=server \
  -f "${script_dir}/15-openid-connect-plugin.yaml" \
  >/dev/null

sudo kubectl apply -f "${script_dir}/15-keycloak.yaml"
sudo kubectl rollout restart deployment/keycloak-oidc \
  --namespace javier
sudo kubectl rollout status deployment/keycloak-oidc \
  --namespace javier \
  --timeout=300s

sudo kubectl apply -f "${script_dir}/15-keycloak-httproute.yaml"
sudo kubectl apply -f "${script_dir}/15-openid-connect-plugin.yaml"
sudo kubectl apply -f "${script_dir}/15-openid-connect-httproute.yaml"

sudo kubectl wait \
  --for=condition=Programmed \
  gateway/kong \
  --namespace kong \
  --timeout=60s

echo 'Laboratorio OpenID Connect desplegado.'

