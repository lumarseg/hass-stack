# Home Assistant Stack

Stack de Docker Compose para desplegar Home Assistant detrás de Traefik con SSL automático.

## Requisitos Previos

- Docker y Docker Compose instalados
- Traefik corriendo en el host
- Redes Docker creadas:
  ```bash
  docker network create backend_net
  docker network create proxy_net
  ```
- Volumen externo `hass_data` (debe existir previamente)

## Configuración

1. Crear archivo `.env` con las variables necesarias:
   ```bash
   GENERIC_TIMEZONE=Europe/Madrid
   ```

2. Ajustar el dominio en `docker-compose.yml` si es necesario (actualmente: `app.hass.luismaroto.com`)

## Despliegue

```bash
# Iniciar el stack
docker compose up -d

# Configurar proxy reverso (importante para evitar errores 400)
./fix-hass-proxy.sh

# Ver logs
docker logs hass -f
```

## Acceso

Una vez desplegado, accede a Home Assistant en: `https://app.hass.luismaroto.com`

## Características

- SSL automático con Let's Encrypt
- Rate limiting (200 req/min)
- Headers de seguridad configurados
- Healthchecks automáticos
- Soporte para dispositivos USB (Zigbee/Z-Wave)
- Logs rotados automáticamente

## Comandos Útiles

```bash
# Reiniciar
docker restart hass

# Detener
docker compose down

# Actualizar
docker compose pull
docker compose up -d

# Ver logs
docker logs hass --tail 50

# Backup de configuración
docker exec hass cp /config/configuration.yaml /config/configuration.yaml.backup
```

## Solución de Problemas

### Error 400: Bad Request

Si ves errores 400 al acceder, ejecuta el script de reparación:
```bash
./fix-hass-proxy.sh
```

### El contenedor no inicia

Verifica que:
- Las redes `backend_net` y `proxy_net` existen
- El volumen externo `hass_data` existe
- El dispositivo `/dev/ttyUSB0` está disponible (o comenta esa línea si no tienes dispositivos USB)
