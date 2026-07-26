#!/usr/bin/env bash
set -euo pipefail

base_url="${BASE_URL:-http://echo.javiercd.es}"
proxy_ip="${PROXY_IP:-192.168.121.200}"
keycloak_port="${KEYCLOAK_PORT:-18080}"
host="${base_url#*://}"

sudo kubectl port-forward \
  --namespace javier \
  service/keycloak \
  "${keycloak_port}:8080" \
  >/tmp/keycloak-port-forward.log 2>&1 &
forward_pid=$!

cleanup() {
  kill "$forward_pid" 2>/dev/null || true
}
trap cleanup EXIT

for attempt in $(seq 1 30); do
  if curl --fail --silent --show-error \
    "http://127.0.0.1:${keycloak_port}/realms/kong-lab" \
    >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

expect_status() {
  local label="$1"
  local expected="$2"
  shift 2
  local actual attempt
  for attempt in $(seq 1 10); do
    actual="$(curl --silent --show-error \
      --output /dev/null \
      --write-out '%{http_code}' \
      --resolve "${host}:80:${proxy_ip}" \
      "$@")"
    if [ "$actual" = "$expected" ]; then
      echo "PASS ${label} ${actual}"
      return
    fi
    sleep 1
  done
  echo "FAIL ${label} expected=${expected} actual=${actual}"
  exit 1
}

expect_status 'oauth2 introspection missing token' 401 \
  "${base_url}/oauth2-introspection"

expect_status 'oauth2 introspection invalid token' 401 \
  --header 'Authorization: Bearer token-inventado' \
  "${base_url}/oauth2-introspection"

token_response="$(curl --fail --silent --show-error \
  --user 'kong-introspection:client-secret' \
  --data 'grant_type=client_credentials' \
  "http://127.0.0.1:${keycloak_port}/realms/kong-lab/protocol/openid-connect/token")"

access_token="$(echo "$token_response" \
  | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')"
expires_in="$(echo "$token_response" \
  | sed -n 's/.*"expires_in":\([0-9]*\).*/\1/p')"

test -n "$access_token"
test -n "$expires_in"

introspection_response="$(curl --fail --silent --show-error \
  --user 'kong-introspection:client-secret' \
  --data-urlencode "token=${access_token}" \
  "http://127.0.0.1:${keycloak_port}/realms/kong-lab/protocol/openid-connect/token/introspect")"

case "$introspection_response" in
  *'"active":true'*)
    echo 'PASS Keycloak reports active=true'
    ;;
  *)
    echo "FAIL Keycloak introspection: ${introspection_response}"
    exit 1
    ;;
esac

expect_status 'oauth2 introspection valid token' 200 \
  --header "Authorization: Bearer ${access_token}" \
  "${base_url}/oauth2-introspection"

sleep "$((expires_in + 1))"

expect_status 'oauth2 introspection expired token' 401 \
  --header "Authorization: Bearer ${access_token}" \
  "${base_url}/oauth2-introspection"

echo 'All community OAuth 2.0 introspection checks passed.'
