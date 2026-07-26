#!/usr/bin/env bash
set -euo pipefail

KUBECTL=(sudo kubectl)
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
posts_dir="$(cd -- "${script_dir}/../posts" && pwd)"

for file in \
  "${posts_dir}/19-autenticacion-oauth2/19-oauth2-configmap.yaml" \
  "${posts_dir}/18-autenticacion-ldap/18-ldap-httproute.yaml" \
  "${posts_dir}/18-autenticacion-ldap/18-ldap-plugin.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-httproute.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-anonymous-consumer.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-anonymous-plugin.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-consumer.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-secret.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-key-auth-plugin.yaml" \
  "${posts_dir}/17-autenticacion-session/17-session-session-plugin.yaml" \
  "${posts_dir}/16-autenticacion-saml/16-saml-httproute.yaml" \
  "${posts_dir}/16-autenticacion-saml/16-saml-plugin.yaml" \
  "${posts_dir}/16-autenticacion-saml/16-keycloak-httproute.yaml" \
  "${posts_dir}/16-autenticacion-saml/16-keycloak.yaml" \
  "${posts_dir}/16-autenticacion-saml/16-saml-bridge-secrets.yaml" \
  "${posts_dir}/15-autenticacion-openid-connect/15-openid-connect-httproute.yaml" \
  "${posts_dir}/15-autenticacion-openid-connect/15-openid-connect-plugin.yaml" \
  "${posts_dir}/15-autenticacion-openid-connect/15-keycloak-httproute.yaml" \
  "${posts_dir}/15-autenticacion-openid-connect/15-keycloak.yaml" \
  "${posts_dir}/15-autenticacion-openid-connect/15-openid-connect-secrets.yaml" \
  "${posts_dir}/14-autenticacion-oauth2-introspection/14-oauth2-introspection-httproute.yaml" \
  "${posts_dir}/14-autenticacion-oauth2-introspection/14-oauth2-introspection-plugin.yaml" \
  "${posts_dir}/14-autenticacion-oauth2-introspection/14-oidc-client-secret.yaml" \
  "${posts_dir}/14-autenticacion-oauth2-introspection/14-keycloak.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-httproute.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-consumer.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-secret.yaml" \
  "${posts_dir}/13-autenticacion-jwt/13-jwt-plugin.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-httproute.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-consumer.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-secret.yaml" \
  "${posts_dir}/12-autenticacion-hmac-auth/12-hmac-auth-plugin.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-httproute.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-consumer.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-secret.yaml" \
  "${posts_dir}/11-autenticacion-key-auth/11-key-auth-plugin.yaml" \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-httproute.yaml" \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-consumer.yaml" \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-secret.yaml" \
  "${posts_dir}/10-autenticacion-basic-auth/10-basic-auth-plugin.yaml"; do
  "${KUBECTL[@]}" delete -f "$file" --ignore-not-found
done
