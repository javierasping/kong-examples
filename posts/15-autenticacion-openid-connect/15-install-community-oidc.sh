#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
plugin_commit='a4ff261eac3f76b23d564f8e399804fd7ded1eb8'
openidc_version='v1.9.0'
work_dir="$(mktemp -d /tmp/kong-openid-connect.XXXXXX)"
plugin_dir="${work_dir}/plugin"
openidc_dir="${work_dir}/openidc"
kubeconfig='/etc/rancher/k3s/k3s.yaml'

cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

mkdir -p "$plugin_dir" "$openidc_dir"

curl --fail --silent --show-error --location \
  "https://codeload.github.com/cuongntr/kong-openid-connect-plugin/tar.gz/${plugin_commit}" \
  | tar -xz --strip-components=4 --wildcards \
      -C "$plugin_dir" '*/kong/plugins/kong-openid-connect/*.lua'

curl --fail --silent --show-error --location \
  "https://codeload.github.com/zmartzone/lua-resty-openidc/tar.gz/refs/tags/${openidc_version}" \
  | tar -xz --strip-components=3 --wildcards \
      -C "$openidc_dir" '*/lib/resty/openidc.lua'

check_file() {
  local expected="$1"
  local file="$2"
  local actual
  actual="$(sha256sum "$file" | cut -d ' ' -f 1)"
  if [ "$actual" != "$expected" ]; then
    echo "Checksum incorrecto para ${file}"
    echo "Esperado: ${expected}"
    echo "Obtenido: ${actual}"
    exit 1
  fi
}

check_file 'a0154ef187da3a585d339e7a54652763c935d753ed150326bea3e46a83f6e9b9' "${plugin_dir}/handler.lua"
check_file '978422e9e9c285ca2387e9600e418e85bb85ced5a22fbef272e41c583251c4f5' "${plugin_dir}/schema.lua"
check_file '9e3e18ba4361b8f7b10d3da6d45aded4686b7a3908fd02d5ad1b99300c78f4ff' "${plugin_dir}/utils.lua"
check_file '781193ca5a988c6895915b0053823e9bd22c8fe532d4d8a41b5099a0e275767c' "${openidc_dir}/openidc.lua"

sudo kubectl create configmap kong-plugin-openid-connect \
  --namespace kong \
  --from-file="$plugin_dir" \
  --dry-run=client \
  --output yaml \
  | sudo kubectl apply -f -

sudo kubectl create configmap kong-resty-openidc \
  --namespace kong \
  --from-file="$openidc_dir" \
  --dry-run=client \
  --output yaml \
  | sudo kubectl apply -f -

sudo env KUBECONFIG="$kubeconfig" \
  helm repo add kong https://charts.konghq.com --force-update

sudo env KUBECONFIG="$kubeconfig" helm repo update kong

sudo env KUBECONFIG="$kubeconfig" \
  helm upgrade kong kong/ingress \
    --namespace kong \
    --version 0.24.0 \
    --reuse-values \
    --values "${script_dir}/15-community-oidc-values.yaml" \
    --wait

sudo kubectl rollout status deployment/kong-gateway \
  --namespace kong \
  --timeout=180s

echo 'Plugin comunitario kong-openid-connect instalado en Kong Gateway.'

