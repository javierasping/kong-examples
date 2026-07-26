#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
plugin_version='v1.4.0-1'
openidc_version='v1.7.6'
work_dir="$(mktemp -d /tmp/kong-community-oidc.XXXXXX)"
plugin_dir="${work_dir}/plugin"
openidc_dir="${work_dir}/openidc"
kubeconfig='/etc/rancher/k3s/k3s.yaml'

cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

mkdir -p "$plugin_dir" "$openidc_dir"

curl --fail --silent --show-error --location \
  "https://codeload.github.com/revomatico/kong-oidc/tar.gz/refs/tags/${plugin_version}" \
  | tar -xz --strip-components=4 --wildcards \
      -C "$plugin_dir" '*/kong/plugins/oidc/*.lua'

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

check_file '1e714dd19e0802539afb534c2b83bcf1640b9a6d66ea29aa62b38e4c74ef67b6' "${plugin_dir}/filter.lua"
check_file '50c2c8569729f086ffe33c7047619eac3c334cb0381ff30e4593de994610292e' "${plugin_dir}/handler.lua"
check_file 'f809acb5a4147620461fd65747629027f0a7a2f7c11dee3843f7c3df69cb43ac' "${plugin_dir}/schema.lua"
check_file '868c7d97e68e2bd9965254fbc50658271775a4a8a441ec5739d9a457e330b7e1' "${plugin_dir}/session.lua"
check_file 'f6b42444b37c682ccf3d38ada392410858fdac7b963aec7318205aad34bf8816' "${plugin_dir}/utils.lua"
check_file '54dff339bd77f2fa1095474146786ff4316371e04a083eb6be5551a6bed975ad' "${openidc_dir}/openidc.lua"

sudo kubectl create configmap kong-plugin-oidc \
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
    --values "${script_dir}/14-community-oidc-values.yaml" \
    --wait

sudo kubectl rollout status deployment/kong-gateway \
  --namespace kong \
  --timeout=180s

echo 'Plugin comunitario oidc instalado en Kong Gateway.'
