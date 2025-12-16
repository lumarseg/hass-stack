#!/bin/bash

# Script para reparar error 400: Bad Request en Home Assistant con nginx-proxy
# Uso: ./fix-hass-proxy.sh [nombre_contenedor_hass]

set -e

# Nombre del contenedor Home Assistant (por defecto)
HASS_CONTAINER=${1:-"n8n-hass"}

echo "🔧 Reparando configuración de proxy para Home Assistant..."
echo "Contenedor: $HASS_CONTAINER"

# Verificar que el contenedor existe
if ! docker ps | grep -q "$HASS_CONTAINER"; then
    echo "❌ Error: Contenedor $HASS_CONTAINER no encontrado"
    echo "Contenedores disponibles:"
    docker ps --format "table {{.Names}}\t{{.Status}}"
    exit 1
fi

echo "📁 Creando backup de configuration.yaml..."
docker exec "$HASS_CONTAINER" cp /config/configuration.yaml /config/configuration.yaml.backup.$(date +%Y%m%d_%H%M%S)

# Detectar la subred de proxy_net automáticamente
echo "🔍 Detectando subred de proxy_net..."
PROXY_SUBNET=$(docker network inspect proxy_net --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}')
if [ -z "$PROXY_SUBNET" ]; then
    echo "❌ Error: No se pudo detectar la subred de proxy_net"
    exit 1
fi
echo "Subred detectada: $PROXY_SUBNET"

echo "⚙️  Configurando trusted_proxies..."
cat > /tmp/hass-config.yaml << EOF
# Loads default set of integrations. Do not remove.
default_config:

# HTTP configuration for reverse proxy
http:
  use_x_forwarded_for: true
  trusted_proxies:
    - ${PROXY_SUBNET}

# Load frontend themes from the themes folder
frontend:
  themes: !include_dir_merge_named themes

automation: !include automations.yaml
script: !include scripts.yaml
scene: !include scenes.yaml
EOF

docker cp /tmp/hass-config.yaml "$HASS_CONTAINER":/config/configuration.yaml
rm /tmp/hass-config.yaml

echo "🔄 Reiniciando Home Assistant..."
docker restart "$HASS_CONTAINER"

echo "⏳ Esperando a que Home Assistant inicie..."
sleep 30

# Verificar que no hay errores de proxy
echo "✅ Verificando logs..."
if docker logs "$HASS_CONTAINER" --tail 10 | grep -q "reverse proxy.*not set-up"; then
    echo "❌ Aún hay errores de proxy. Revisa los logs:"
    docker logs "$HASS_CONTAINER" --tail 5
    exit 1
else
    echo "✅ ¡Home Assistant configurado correctamente!"
    echo "🌐 Puedes acceder a: https://app.hass.luismaroto.com/"
fi

echo "📋 Para revisar logs: docker logs $HASS_CONTAINER --tail 20"
echo "🔙 Para restaurar backup: docker exec $HASS_CONTAINER cp /config/configuration.yaml.backup.* /config/configuration.yaml"