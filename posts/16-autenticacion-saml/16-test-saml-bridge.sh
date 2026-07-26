#!/usr/bin/env bash
set -euo pipefail

gateway_url="${GATEWAY_URL:-http://echo.javiercd.es/saml}"
username="${SAML_USERNAME:-alice}"
password="${SAML_PASSWORD:-alice-password}"

test_dir="$(mktemp -d)"
trap 'rm -rf "$test_dir"' EXIT
cookie_jar="${test_dir}/cookies"

curl --fail --silent --show-error --location \
  --cookie-jar "$cookie_jar" \
  --cookie "$cookie_jar" \
  --dump-header "${test_dir}/initial-headers" \
  --output "${test_dir}/login.html" \
  "$gateway_url"

grep --quiet 'SAMLRequest=' "${test_dir}/initial-headers"
grep --quiet '<title>Sign in to saml-idp</title>' "${test_dir}/login.html"

login_action="$(sed -n \
  's/.*<form id="kc-form-login"[^>]*action="\([^"]*\)".*/\1/p' \
  "${test_dir}/login.html" | sed 's/&amp;/\&/g')"
test -n "$login_action"

curl --fail --silent --show-error \
  --cookie-jar "$cookie_jar" \
  --cookie "$cookie_jar" \
  --output "${test_dir}/saml-post.html" \
  --data-urlencode "username=${username}" \
  --data-urlencode "password=${password}" \
  --data-urlencode 'credentialId=' \
  "$login_action"

saml_action="$(sed -n \
  's/.*<form name="saml-post-binding"[^>]*action="\([^"]*\)".*/\1/p' \
  "${test_dir}/saml-post.html")"
saml_response="$(sed -n \
  's/.*name="SAMLResponse" value="\([^"]*\)".*/\1/p' \
  "${test_dir}/saml-post.html")"
relay_state="$(sed -n \
  's/.*name="RelayState" value="\([^"]*\)".*/\1/p' \
  "${test_dir}/saml-post.html")"
test -n "$saml_action"
test -n "$saml_response"
test -n "$relay_state"

echo "$saml_response" | base64 --decode >"${test_dir}/saml-response.xml"
grep --quiet '<dsig:Signature' "${test_dir}/saml-response.xml"
grep --quiet '<saml:NameID[^>]*>alice@example.test</saml:NameID>' \
  "${test_dir}/saml-response.xml"

curl --fail --silent --show-error --location \
  --cookie-jar "$cookie_jar" \
  --cookie "$cookie_jar" \
  --dump-header "${test_dir}/final-headers" \
  --output "${test_dir}/final-body" \
  --data-urlencode "SAMLResponse=${saml_response}" \
  --data-urlencode "RelayState=${relay_state}" \
  "$saml_action"

if grep --quiet 'id="kc-idp-review-profile-form"' "${test_dir}/final-body"; then
  review_action="$(sed -n \
    's/.*<form id="kc-idp-review-profile-form"[^>]*action="\([^"]*\)".*/\1/p' \
    "${test_dir}/final-body" | sed 's/&amp;/\&/g')"

  curl --fail --silent --show-error --location \
    --cookie-jar "$cookie_jar" \
    --cookie "$cookie_jar" \
    --dump-header "${test_dir}/review-headers" \
    --output "${test_dir}/review-body" \
    --data-urlencode "username=${username}" \
    --data-urlencode 'email=alice@example.test' \
    --data-urlencode 'firstName=Alice' \
    --data-urlencode 'lastName=SAML' \
    "$review_action"

  cp "${test_dir}/review-headers" "${test_dir}/final-headers"
  cp "${test_dir}/review-body" "${test_dir}/final-body"
fi

final_status="$(awk '/^HTTP/{status=$2} END{print status}' \
  "${test_dir}/final-headers")"
test "$final_status" = '200'
grep --quiet 'Hola desde Kong Gateway KIC' "${test_dir}/final-body"

echo 'Petición inicial sin sesión: HTTP 302'
echo 'SAML AuthnRequest: detectada'
echo 'SAML Response firmada: detectada'
echo 'NameID validado: alice@example.test'
echo "Respuesta final: HTTP ${final_status}"
cat "${test_dir}/final-body"
