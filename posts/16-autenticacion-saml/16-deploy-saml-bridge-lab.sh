#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

sudo kubectl get gateway kong -n kong
sudo kubectl apply -f "${script_dir}/16-saml-bridge-secrets.yaml"
sudo kubectl apply --dry-run=server -f "${script_dir}/16-saml-plugin.yaml" >/dev/null
sudo kubectl apply -f "${script_dir}/16-keycloak.yaml"
sudo kubectl rollout restart deployment/keycloak-saml -n javier
sudo kubectl rollout status deployment/keycloak-saml -n javier --timeout=300s
sudo kubectl apply -f "${script_dir}/16-keycloak-httproute.yaml"

sudo kubectl port-forward \
  --namespace javier \
  service/keycloak-saml \
  18082:8080 \
  >/tmp/keycloak-saml-port-forward.log 2>&1 &
port_forward_pid="$!"
trap 'kill "$port_forward_pid" 2>/dev/null || true' EXIT

for attempt in $(seq 1 30); do
  if curl --fail --silent --show-error \
    'http://127.0.0.1:18082/realms/kong-saml-broker' \
    >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

KEYCLOAK_ADMIN_URL='http://127.0.0.1:18082' \
  "${script_dir}/16-configure-saml-broker.sh"
sudo kubectl apply -f "${script_dir}/16-saml-plugin.yaml"
sudo kubectl apply -f "${script_dir}/16-saml-httproute.yaml"

echo 'Puente SAML a OIDC desplegado.'
