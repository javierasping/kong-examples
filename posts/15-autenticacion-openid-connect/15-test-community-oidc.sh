#!/usr/bin/env bash
set -euo pipefail

base_url="${BASE_URL:-http://echo.javiercd.es}"
oidc_path="${OIDC_PATH:-/oidc}"
cookie_file="$(mktemp)"
headers_file="$(mktemp)"
body_file="$(mktemp)"

cleanup() {
  rm -f "$cookie_file" "$headers_file" "$body_file"
}
trap cleanup EXIT

initial_status="$(curl --silent --show-error \
  --dump-header "$headers_file" \
  --output /dev/null \
  --cookie-jar "$cookie_file" \
  --write-out '%{http_code}' \
  "${base_url}${oidc_path}")"

if [ "$initial_status" != '302' ]; then
  echo "FAIL initial redirect expected=302 actual=${initial_status}"
  exit 1
fi
echo 'PASS initial OIDC redirect 302'

authorization_url="$(sed -n 's/^Location: \(.*\)\r$/\1/p' "$headers_file")"
case "$authorization_url" in
  http://keycloak.192.168.121.200.nip.io/*)
    echo 'PASS authorization redirect targets Keycloak'
    ;;
  *)
    echo "FAIL unexpected authorization URL: ${authorization_url}"
    exit 1
    ;;
esac

login_page="$(curl --fail --silent --show-error \
  --cookie "$cookie_file" \
  --cookie-jar "$cookie_file" \
  "$authorization_url")"

login_action="$(echo "$login_page" \
  | sed -n 's/.*<form id="kc-form-login".* action="\([^"]*\)".*/\1/p' \
  | sed 's/&amp;/\&/g')"

if [ -z "$login_action" ]; then
  echo 'FAIL Keycloak login form was not found'
  exit 1
fi
echo 'PASS Keycloak login form received'

final_status="$(curl --silent --show-error \
  --location \
  --dump-header "$headers_file" \
  --output "$body_file" \
  --cookie "$cookie_file" \
  --cookie-jar "$cookie_file" \
  --data-urlencode 'username=alice' \
  --data-urlencode 'password=alice-password' \
  --data-urlencode 'credentialId=' \
  --write-out '%{http_code}' \
  "$login_action")"

if [ "$final_status" != '200' ]; then
  echo "FAIL Authorization Code callback expected=200 actual=${final_status}"
  exit 1
fi

if ! grep -q 'Hola desde Kong Gateway KIC' "$body_file"; then
  echo 'FAIL callback did not reach the echo Service'
  exit 1
fi
echo 'PASS Authorization Code callback 200'

session_status="$(curl --silent --show-error \
  --output /dev/null \
  --cookie "$cookie_file" \
  --write-out '%{http_code}' \
  "${base_url}${oidc_path}")"

if [ "$session_status" != '200' ]; then
  echo "FAIL session reuse expected=200 actual=${session_status}"
  exit 1
fi
echo 'PASS OIDC session reuse 200'
echo 'All community OpenID Connect checks passed.'

