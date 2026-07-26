# Laboratorios de Kong Gateway

Este repositorio contiene los manifiestos YAML, archivos de configuración y
scripts utilizados en la serie de artículos sobre Kong Gateway.

## Estructura

```text
.
├── posts
│   ├── 02-instalacion-docker-hibrido
│   ├── 03-instalacion-kic
│   ├── 10-autenticacion-basic-auth
│   ├── 11-autenticacion-key-auth
│   ├── 12-autenticacion-hmac-auth
│   ├── 13-autenticacion-jwt
│   ├── 14-autenticacion-oauth2-introspection
│   ├── 15-autenticacion-openid-connect
│   ├── 16-autenticacion-saml
│   ├── 17-autenticacion-session
│   ├── 18-autenticacion-ldap
│   └── 19-autenticacion-oauth2
├── scripts
└── vagrant
```

Cada directorio de `posts/` corresponde al número y slug de un artículo. Los
scripts que actúan sobre varios laboratorios están en `scripts/`.

El post 01 no tiene un directorio porque no utiliza archivos YAML ni scripts.

## Escenario KIC

Los posts 03 y 10–19 comparten el escenario de Kubernetes creado con Vagrant,
k3s, Kong Ingress Controller y Gateway API.

Primero levanta la máquina:

```bash
cd vagrant
vagrant up
vagrant ssh
```

Para el despliegue híbrido del post 02:

```bash
cd posts/02-instalacion-docker-hibrido
cp .env.example .env
./generate-certificates.sh
docker compose up -d
```

Para aplicar conjuntamente los plugins de autenticación open source desde una
máquina que tenga acceso al clúster:

```bash
./scripts/apply-oss.sh
./scripts/test-oss.sh
```

El laboratorio comunitario del post 14 se administra con sus propios scripts:

```bash
cd posts/14-autenticacion-oauth2-introspection
./14-install-community-oidc.sh
./14-deploy-community-oidc-lab.sh
./14-test-community-oidc.sh
```

Los posts 15 y 16 reutilizan una alternativa comunitaria OpenID Connect. En el
post 16, Keycloak termina y valida SAML antes de entregar a Kong un
Authorization Code:

```bash
cd posts/16-autenticacion-saml
./16-deploy-saml-bridge-lab.sh
./16-test-saml-bridge.sh
```

El post 19 documenta una incompatibilidad de topología:
el plugin OAuth 2.0 Authentication necesita modo `traditional` y base de datos.
