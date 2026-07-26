#!/usr/bin/env bash
set -euo pipefail

base_url="${KEYCLOAK_URL:-http://saml.192.168.121.200.nip.io}"
admin_url="${KEYCLOAK_ADMIN_URL:-${base_url}}"

admin_response="$(curl --fail --silent --show-error \
  --data 'client_id=admin-cli' \
  --data 'username=admin' \
  --data 'password=admin' \
  --data 'grant_type=password' \
  "${admin_url}/realms/master/protocol/openid-connect/token")"

admin_token="$(echo "$admin_response" \
  | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')"
test -n "$admin_token"

descriptor="$(curl --fail --silent --show-error \
  "${admin_url}/realms/saml-idp/protocol/saml/descriptor")"

signing_certificate="$(echo "$descriptor" \
  | tr -d '\n\r ' \
  | sed -n 's|.*<ds:X509Certificate>\([^<]*\)</ds:X509Certificate>.*|\1|p')"
test -n "$signing_certificate"

broker_entity="${base_url}/realms/kong-saml-broker"
sso_url="${base_url}/realms/saml-idp/protocol/saml"

provider_json="$(echo \
  "{\"alias\":\"saml-idp\",\"displayName\":\"SAML IdP\",\"providerId\":\"saml\",\"enabled\":true,\"updateProfileFirstLoginMode\":\"off\",\"trustEmail\":true,\"storeToken\":false,\"addReadTokenRoleOnCreate\":false,\"linkOnly\":false,\"firstBrokerLoginFlowAlias\":\"first broker login\",\"config\":{\"singleSignOnServiceUrl\":\"${sso_url}\",\"singleLogoutServiceUrl\":\"${sso_url}\",\"nameIDPolicyFormat\":\"urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress\",\"principalType\":\"SUBJECT\",\"syncMode\":\"IMPORT\",\"allowCreate\":\"true\",\"validateSignature\":\"true\",\"wantAssertionsSigned\":\"true\",\"wantAuthnRequestsSigned\":\"false\",\"postBindingAuthnRequest\":\"false\",\"postBindingResponse\":\"true\",\"postBindingLogout\":\"true\",\"signSpMetadata\":\"false\",\"signatureAlgorithm\":\"RSA_SHA256\",\"xmlSigKeyInfoKeyNameTransformer\":\"KEY_ID\",\"entityId\":\"${broker_entity}\",\"signingCertificate\":\"${signing_certificate}\"}}")"

status="$(curl --silent --show-error \
  --output /dev/null \
  --write-out '%{http_code}' \
  --request POST \
  --header "Authorization: Bearer ${admin_token}" \
  --header 'Content-Type: application/json' \
  --data "$provider_json" \
  "${admin_url}/admin/realms/kong-saml-broker/identity-provider/instances")"

case "$status" in
  201)
    echo 'Broker SAML configurado.'
    ;;
  409)
    update_status="$(curl --silent --show-error \
      --output /dev/null \
      --write-out '%{http_code}' \
      --request PUT \
      --header "Authorization: Bearer ${admin_token}" \
      --header 'Content-Type: application/json' \
      --data "$provider_json" \
      "${admin_url}/admin/realms/kong-saml-broker/identity-provider/instances/saml-idp")"
    test "$update_status" = '204'
    echo 'Broker SAML actualizado.'
    ;;
  *)
    echo "No se pudo configurar el broker SAML: HTTP ${status}"
    exit 1
    ;;
esac
