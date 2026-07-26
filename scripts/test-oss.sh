#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://echo.javiercd.es}"
HOST="${BASE_URL#*://}"
CURL_OPTIONS=()
if [ -n "${PROXY_IP:-}" ]; then
  CURL_OPTIONS+=(--resolve "${HOST}:80:${PROXY_IP}")
fi

expect() {
  local label="$1"
  local expected="$2"
  local path="$3"
  shift 3
  local actual attempt
  for attempt in {1..10}; do
    actual="$(curl "${CURL_OPTIONS[@]}" -sS -o /dev/null -w '%{http_code}' "$@" "${BASE_URL}${path}")"
    if [ "$actual" = "$expected" ]; then
      echo "PASS ${label} ${actual}"
      return
    fi
    sleep 1
  done
  echo "FAIL ${label} expected=${expected} actual=${actual}"
  exit 1
}

expect 'basic unauthenticated' 401 /basic-auth
expect 'basic invalid' 401 /basic-auth -u alice:incorrecta
expect 'basic authenticated' 200 /basic-auth -u alice:alice-basic-password
expect 'key missing' 401 /key-auth
expect 'key invalid' 401 /key-auth -H 'apikey: incorrecta'
expect 'key authenticated' 200 /key-auth -H 'apikey: my-super-secret-api-key'
expect 'key query disabled' 401 '/key-auth?apikey=my-super-secret-api-key'

TARGET='/hmac-auth'
expect 'hmac missing' 401 "$TARGET"
DATE="$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S GMT')"
SIGNING_STRING="date: ${DATE}\n@request-target: get ${TARGET}\nhost: ${HOST}"
SIGNATURE="$(echo -en "$SIGNING_STRING" | openssl dgst -sha256 -hmac 'hmac-shared-secret' -binary | base64 -w0)"
AUTH_HEADER="hmac username=\"hmac-client\", algorithm=\"hmac-sha256\", headers=\"date @request-target host\", signature=\"${SIGNATURE}\""
expect 'hmac authenticated' 200 "$TARGET" -H "Date: ${DATE}" -H "Authorization: ${AUTH_HEADER}"
expect 'hmac changed target' 401 "${TARGET}/otra-ruta" -H "Date: ${DATE}" -H "Authorization: ${AUTH_HEADER}"

NOW="$(date +%s)"
b64() {
  echo -n "$1" | openssl base64 -A | tr '+/' '-_' | tr -d '='
}
HEADER='{"typ":"JWT","alg":"HS256"}'
PAYLOAD="{\"iss\":\"jwt-client\",\"iat\":${NOW},\"exp\":$((NOW+300))}"
UNSIGNED="$(b64 "$HEADER").$(b64 "$PAYLOAD")"
SIG="$(echo -n "$UNSIGNED" | openssl dgst -sha256 -hmac 'jwt-shared-secret' -binary | openssl base64 -A | tr '+/' '-_' | tr -d '=')"
TOKEN="${UNSIGNED}.${SIG}"
expect 'jwt missing' 401 /jwt
expect 'jwt authenticated' 200 /jwt -H "Authorization: Bearer ${TOKEN}"
INVALID_TOKEN="${UNSIGNED}.A${SIG:1}"
expect 'jwt invalid signature' 401 /jwt -H "Authorization: Bearer ${INVALID_TOKEN}"

EXPIRED_PAYLOAD="{\"iss\":\"jwt-client\",\"iat\":$((NOW-600)),\"exp\":$((NOW-300))}"
EXPIRED_UNSIGNED="$(b64 "$HEADER").$(b64 "$EXPIRED_PAYLOAD")"
EXPIRED_SIG="$(echo -n "$EXPIRED_UNSIGNED" | openssl dgst -sha256 -hmac 'jwt-shared-secret' -binary | openssl base64 -A | tr '+/' '-_' | tr -d '=')"
EXPIRED_TOKEN="${EXPIRED_UNSIGNED}.${EXPIRED_SIG}"
expect 'jwt expired' 401 /jwt -H "Authorization: Bearer ${EXPIRED_TOKEN}"

expect 'ldap missing' 401 /ldap-auth
LDAP_INVALID="$(echo -n 'riemann:incorrecta' | base64 -w0)"
expect 'ldap invalid' 401 /ldap-auth -H "Authorization: ldap ${LDAP_INVALID}"
LDAP_AUTH="$(echo -n 'riemann:password' | base64 -w0)"
expect 'ldap authenticated' 200 /ldap-auth -H "Authorization: ldap ${LDAP_AUTH}"

cookie_file="$(mktemp)"
trap 'rm -f "$cookie_file"' EXIT
expect 'session no credentials' 403 /session -c "$cookie_file"
expect 'session creates cookie' 200 /session -c "$cookie_file" -H 'apikey: session-api-key'
expect 'session reuses cookie' 200 /session -b "$cookie_file"
expect 'session invalid cookie' 403 /session -H 'Cookie: session=valor-manipulado'

echo 'All open source authentication checks passed.'
