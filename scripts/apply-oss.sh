#!/usr/bin/env bash
set -euo pipefail

KUBECTL=(sudo kubectl)
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
posts_dir="$(cd -- "${script_dir}/../posts" && pwd)"

"${KUBECTL[@]}" get gateway kong -n kong
"${KUBECTL[@]}" get svc echo -n javier

for file in \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-plugin.yaml" \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-secret.yaml" \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-consumer.yaml" \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-httproute.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-plugin.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-secret.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-consumer.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-httproute.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-plugin.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-secret.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-consumer.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-httproute.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-plugin.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-secret.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-consumer.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-httproute.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-session-plugin.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-key-auth-plugin.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-secret.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-consumer.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-anonymous-plugin.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-anonymous-consumer.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-httproute.yaml" \
  "${posts_dir}/18-autenticacion-ldap/18-ldap-plugin.yaml" \
  "${posts_dir}/18-autenticacion-ldap/18-ldap-httproute.yaml"; do
  "${KUBECTL[@]}" apply -f "$file"
done

echo 'Open source KIC auth resources applied.'
echo 'Enterprise labs are opt-in: run apply-enterprise.sh after installing a license and configuring an IdP.'
