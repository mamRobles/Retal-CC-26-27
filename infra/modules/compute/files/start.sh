#!/usr/bin/env bash
# Genera /opt/retales/.env (permisos 600) con la configuración no secreta y los secretos
# leídos del Key Vault con la identidad administrada de la VM, y arranca la aplicación.
# No imprime secretos: cloud-init guarda esta salida en /var/log/cloud-init-output.log.
set -euo pipefail
cd /opt/retales

# shellcheck source=/dev/null
source ./config.env   # IDENTITY_CLIENT_ID y <SECRETO>_URI

SECRETOS="DB_ADMIN_PASSWORD RETALES_DB_PASSWORD MATERIALES_DB_PASSWORD RETALES_SECRET_KEY MATERIALES_SECRET_KEY SERVICE_TOKEN DJANGO_SUPERUSER_PASSWORD"

pedir_token() {
  curl -sf -H "Metadata: true" \
    "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https%3A%2F%2Fvault.azure.net&client_id=${IDENTITY_CLIENT_ID}" \
    | jq -er .access_token
}

leer_secreto() {  # $1 = URI sin versión del secreto
  curl -sf -H "Authorization: Bearer ${TOKEN}" "$1?api-version=7.4" | jq -er .value
}

# Reintentos: el rol "Key Vault Secrets User" puede tardar unos minutos en propagarse.
for intento in $(seq 1 30); do
  if TOKEN=$(pedir_token) && leer_secreto "${SERVICE_TOKEN_URI}" > /dev/null; then
    break
  fi
  if [ "$intento" -eq 30 ]; then
    echo "ERROR: no se pudo leer el Key Vault tras 30 intentos." >&2
    exit 1
  fi
  echo "Key Vault aún no accesible (intento ${intento}/30); reintento en 20 s." >&2
  sleep 20
done

umask 077
cp config.env .env.tmp
for nombre in $SECRETOS; do
  uri_var="${nombre}_URI"
  valor=$(leer_secreto "${!uri_var}")
  printf '%s=%s\n' "$nombre" "$valor" >> .env.tmp
done
mv .env.tmp .env
chmod 600 .env
unset valor TOKEN
echo "Secretos escritos en /opt/retales/.env (600)."

docker compose pull
docker compose up -d