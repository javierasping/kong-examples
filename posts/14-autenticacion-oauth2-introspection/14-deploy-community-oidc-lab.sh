#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

sudo kubectl get gateway kong -n kong

sudo kubectl apply -f "${script_dir}/14-oidc-client-secret.yaml"

echo 'Validando que el plugin comunitario oidc está cargado...'
sudo kubectl apply \
  --dry-run=server \
  -f "${script_dir}/14-oauth2-introspection-plugin.yaml" \
  >/dev/null

sudo kubectl apply -f "${script_dir}/14-keycloak.yaml"
sudo kubectl rollout restart deployment/keycloak \
  --namespace javier
sudo kubectl rollout status deployment/keycloak \
  --namespace javier \
  --timeout=300s

sudo kubectl apply -f "${script_dir}/14-oauth2-introspection-plugin.yaml"
sudo kubectl apply -f "${script_dir}/14-oauth2-introspection-httproute.yaml"

for attempt in $(seq 1 30); do
  accepted="$(sudo kubectl get httproute oauth2-introspection \
    --namespace javier \
    --output jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].status}' \
    2>/dev/null || true)"
  if [ "$accepted" = 'True' ]; then
    echo 'HTTPRoute oauth2-introspection aceptada por el Gateway.'
    exit 0
  fi
  sleep 1
done

echo 'La HTTPRoute no fue aceptada dentro del tiempo esperado.'
sudo kubectl describe httproute oauth2-introspection -n javier
exit 1
