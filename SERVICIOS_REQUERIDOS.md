# 🚀 Resumen de Servicios para Mastodon en EasyPanel

## 📦 Servicios Requeridos (Contenedores Independientes)

### 1. **PostgreSQL** 
**Nombre sugerido en EasyPanel:** `mastodon-db`

**Especificaciones:**
- **Imagen:** `postgres:16-alpine`
- **Puerto interno:** 5432
- **Puerto expuesto:** 5432 (opcional, solo si necesitas acceso externo)
- **Variables de entorno:**
  ```
  POSTGRES_USER=mastodon
  POSTGRES_PASSWORD=TU_PASSWORD_SEGURO
  POSTGRES_DB=mastodon_production
  ```
- **Volumen persistente:** `/var/lib/postgresql/data`
- **Recursos mínimos:**
  - CPU: 0.5 core
  - RAM: 512MB
  - Disco: 5GB (crece con el uso)
- **Health check:** `pg_isready -U postgres`

**Propósito:** Base de datos principal que almacena usuarios, posts, relaciones y toda la información crítica.

---

### 2. **Redis**
**Nombre sugerido en EasyPanel:** `mastodon-redis`

**Especificaciones:**
- **Imagen:** `redis:7-alpine`
- **Puerto interno:** 6379
- **Puerto expuesto:** 6379 (opcional)
- **Variables de entorno:** Ninguna requerida
- **Comando:** `redis-server --appendonly yes`
- **Volumen persistente:** `/data`
- **Recursos mínimos:**
  - CPU: 0.25 core
  - RAM: 256MB
  - Disco: 1GB
- **Health check:** `redis-cli ping`

**Propósito:** Gestiona caché de sesiones, colas de trabajos de Sidekiq y datos temporales.

---

### 3. **Elasticsearch** (OPCIONAL pero recomendado)
**Nombre sugerido en EasyPanel:** `mastodon-elasticsearch`

**Especificaciones:**
- **Imagen:** `docker.elastic.co/elasticsearch/elasticsearch:8.15.0`
- **Puerto interno:** 9200
- **Puerto expuesto:** No necesario (solo interno)
- **Variables de entorno:**
  ```
  ES_JAVA_OPTS=-Xms512m -Xmx512m
  xpack.license.self_generated.type=basic
  xpack.security.enabled=false
  xpack.watcher.enabled=false
  xpack.graph.enabled=false
  xpack.ml.enabled=false
  bootstrap.memory_lock=true
  cluster.name=mastodon-es
  discovery.type=single-node
  thread_pool.write.queue_size=1000
  ```
- **Volumen persistente:** `/usr/share/elasticsearch/data`
- **Recursos mínimos:**
  - CPU: 1 core
  - RAM: 1GB (recomendado 2GB)
  - Disco: 5GB
- **Ulimits:**
  - memlock: -1
  - nofile: 65536

**Propósito:** Proporciona búsqueda de texto completo avanzada en posts, hashtags y cuentas.

---

### 4. **MinIO** (Almacenamiento S3-compatible)
**Nombre sugerido en EasyPanel:** `mastodon-minio`

**Especificaciones:**
- **Imagen:** `minio/minio:latest`
- **Puertos internos:** 9000 (API), 9001 (Consola Web)
- **Puertos expuestos:** 
  - 9000 (API)
  - 9001 (Consola Web - para gestión)
- **Variables de entorno:**
  ```
  MINIO_ROOT_USER=mastodon
  MINIO_ROOT_PASSWORD=TU_PASSWORD_MINIO_SEGURO
  ```
- **Comando:** `server /data --console-address ":9001"`
- **Volumen persistente:** `/data`
- **Recursos mínimos:**
  - CPU: 0.5 core
  - RAM: 512MB
  - Disco: 20GB+ (crece significativamente con contenido multimedia)
- **Health check:** `curl -f http://localhost:9000/minio/health/live`

**Propósito:** Almacena imágenes, videos, avatares, headers y archivos multimedia.

**Alternativas:**
- AWS S3
- DigitalOcean Spaces
- Wasabi
- Backblaze B2
- Cualquier servicio compatible con S3

---

### 5. **Mastodon Web**
**Nombre sugerido en EasyPanel:** `mastodon-web`

**Especificaciones:**
- **Imagen:** `ghcr.io/mastodon/mastodon:v4.5.7`
- **Puerto interno:** 3000
- **Puerto expuesto:** 3000 (a través de reverse proxy)
- **Comando:** `bundle exec puma -C config/puma.rb`
- **Archivo de entorno:** `.env.production` (montar o pasar variables)
- **Volumen persistente:** `/mastodon/public/system` (compartido con sidekiq)
- **Variables de entorno claves:**
  ```
  LOCAL_DOMAIN=mastodon.tudominio.com
  DB_HOST=mastodon-db
  DB_PORT=5432
  DB_NAME=mastodon_production
  DB_USER=mastodon
  DB_PASS=password
  REDIS_HOST=mastodon-redis
  REDIS_PORT=6379
  ES_ENABLED=true
  ES_HOST=mastodon-elasticsearch
  ES_PORT=9200
  S3_ENABLED=true
  S3_ENDPOINT=http://mastodon-minio:9000
  S3_BUCKET=mastodon
  ... (ver .env.production.easypanel para lista completa)
  ```
- **Recursos mínimos:**
  - CPU: 1 core
  - RAM: 1GB (recomendado 2GB)
- **Health check:** `curl -s http://localhost:3000/health | grep OK`
- **Depende de:** db, redis

**Propósito:** Interfaz web principal, API REST y renderizado de la aplicación.

---

### 6. **Mastodon Streaming**
**Nombre sugerido en EasyPanel:** `mastodon-streaming`

**Especificaciones:**
- **Imagen:** `ghcr.io/mastodon/mastodon-streaming:v4.5.7`
- **Puerto interno:** 4000
- **Puerto expuesto:** 4000 (a través de reverse proxy)
- **Comando:** `node ./streaming/index.js`
- **Archivo de entorno:** `.env.production` (mismo que web)
- **Variables de entorno:** Mismas conexiones de DB y Redis que web
- **Recursos mínimos:**
  - CPU: 0.5 core
  - RAM: 512MB
- **Health check:** `curl -s http://localhost:4000/api/v1/streaming/health | grep OK`
- **Depende de:** db, redis

**Propósito:** Proporciona actualizaciones en tiempo real mediante WebSockets (timeline live, notificaciones).

---

### 7. **Mastodon Sidekiq**
**Nombre sugerido en EasyPanel:** `mastodon-sidekiq`

**Especificaciones:**
- **Imagen:** `ghcr.io/mastodon/mastodon:v4.5.7`
- **Puerto:** No requiere puerto expuesto
- **Comando:** `bundle exec sidekiq`
- **Archivo de entorno:** `.env.production` (mismo que web)
- **Volumen persistente:** `/mastodon/public/system` (MISMO volumen que web)
- **Variables de entorno:** Mismas que web
- **Recursos mínimos:**
  - CPU: 1 core
  - RAM: 1GB (recomendado 2GB)
- **Health check:** `ps aux | grep '[s]idekiq\ 8'`
- **Depende de:** db, redis

**Propósito:** Procesador de trabajos en segundo plano: correos, notificaciones, federación, importación/exportación, limpieza.

---

## 🔗 Configuración de Red en EasyPanel

### Opción 1: Red Interna
Crea una red Docker llamada `mastodon-network` y conecta todos los contenedores a ella. Los contenedores se comunicarán usando sus nombres como hostnames.

```yaml
networks:
  - mastodon-network
```

### Opción 2: Links entre contenedores
En EasyPanel, configura los links/dependencias entre contenedores:
- `mastodon-web` → `mastodon-db`, `mastodon-redis`, `mastodon-elasticsearch`, `mastodon-minio`
- `mastodon-streaming` → `mastodon-db`, `mastodon-redis`
- `mastodon-sidekiq` → `mastodon-db`, `mastodon-redis`, `mastodon-elasticsearch`, `mastodon-minio`

---

## 🌐 Configuración del Reverse Proxy en EasyPanel

### Reglas de Proxy:

1. **Para el Web UI y API:**
   - Dominio: `mastodon.tudominio.com`
   - Puerto destino: `3000` (mastodon-web)
   - Protocolo: HTTP → HTTPS (SSL/TLS habilitado)
   - WebSocket: No requerido para este servicio

2. **Para Streaming (WebSockets):**
   - Dominio: `mastodon.tudominio.com`
   - Path: `/api/v1/streaming`
   - Puerto destino: `4000` (mastodon-streaming)
   - Protocolo: HTTP → HTTPS (SSL/TLS habilitado)
   - WebSocket: **SÍ, OBLIGATORIO**
   - Upgrade headers: Activado

**Ejemplo de configuración Nginx (si EasyPanel lo permite):**
```nginx
# Web principal
location / {
    proxy_pass http://mastodon-web:3000;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto https;
}

# Streaming
location /api/v1/streaming {
    proxy_pass http://mastodon-streaming:4000;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto https;
    
    # WebSocket support
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    
    proxy_buffering off;
    proxy_redirect off;
    proxy_read_timeout 86400;
}
```

---

## 📊 Recursos Totales Recomendados

### Configuración Pequeña (hasta 100 usuarios activos):
- **CPU:** 4 cores
- **RAM:** 8GB
- **Disco:** 50GB SSD

### Configuración Media (100-500 usuarios activos):
- **CPU:** 8 cores
- **RAM:** 16GB
- **Disco:** 100GB SSD

### Configuración Grande (500+ usuarios activos):
- **CPU:** 16+ cores
- **RAM:** 32GB+
- **Disco:** 200GB+ SSD

---

## 🔧 Pasos de Configuración en EasyPanel

### 1. Crear los Servicios Base
1. **PostgreSQL:** Crear primer contenedor con la configuración mencionada
2. **Redis:** Crear segundo contenedor
3. **MinIO:** Crear tercer contenedor

### 2. Configurar MinIO
1. Acceder a la consola de MinIO (puerto 9001)
2. Crear bucket llamado `mastodon`
3. Configurar política de acceso público para el bucket

### 3. Crear Servicios de Aplicación
1. **Mastodon Web:** Crear con todas las variables de entorno
2. **Mastodon Streaming:** Crear con las variables de entorno
3. **Mastodon Sidekiq:** Crear con las variables de entorno

**Importante:** Todos deben compartir el MISMO archivo `.env.production`

### 4. Inicializar Base de Datos
Ejecutar comandos manualmente (consola de EasyPanel o conectándose al contenedor):
```bash
# En el contenedor mastodon-web
bundle exec rails db:create
bundle exec rails db:migrate
bundle exec rails assets:precompile

# Crear admin
bin/tootctl accounts create admin --email admin@tudominio.com --confirmed --role Owner

# Si usas Elasticsearch
bin/tootctl search deploy
```

### 5. Configurar Reverse Proxy
- Agregar dominio en EasyPanel
- Configurar SSL/TLS con Let's Encrypt
- Configurar las rutas del proxy como se indicó arriba

### 6. Verificar y Probar
- Acceder a `https://mastodon.tudominio.com`
- Verificar que el login funciona
- Verificar que las actualizaciones en tiempo real funcionan
- Subir una imagen de prueba para verificar S3/MinIO

---

## 📝 Checklist de Despliegue

- [ ] PostgreSQL corriendo y saludable
- [ ] Redis corriendo y saludable  
- [ ] MinIO corriendo con bucket `mastodon` creado
- [ ] Elasticsearch corriendo (si se usa)
- [ ] Todos los secretos generados y configurados en .env.production
- [ ] Variables de entorno configuradas correctamente
- [ ] Base de datos creada y migrada
- [ ] Usuario administrador creado
- [ ] Índices de búsqueda creados (si se usa Elasticsearch)
- [ ] Mastodon Web corriendo y respondiendo en puerto 3000
- [ ] Mastodon Streaming corriendo y respondiendo en puerto 4000
- [ ] Mastodon Sidekiq corriendo y procesando trabajos
- [ ] Reverse proxy configurado correctamente
- [ ] SSL/TLS configurado y funcionando
- [ ] Dominio apuntando al servidor
- [ ] WebSockets funcionando correctamente
- [ ] Archivos multimedia subiéndose y sirviendo correctamente
- [ ] Correos electrónicos enviándose (si SMTP configurado)
- [ ] Búsqueda funcionando (si Elasticsearch configurado)

---

## 🎯 Orden de Inicio Recomendado

1. PostgreSQL
2. Redis
3. MinIO
4. Elasticsearch (opcional)
5. *Esperar 30 segundos*
6. Inicializar base de datos
7. Mastodon Web
8. Mastodon Streaming
9. Mastodon Sidekiq

---

## 💡 Notas Importantes

1. **Volumen Compartido:** `mastodon-web` y `mastodon-sidekiq` DEBEN compartir el mismo volumen para `/mastodon/public/system`

2. **Variables de Entorno:** Todos los servicios de Mastodon (web, streaming, sidekiq) deben usar las MISMAS variables de entorno

3. **Secretos:** Genera todos los secretos ANTES de iniciar los servicios y NO los cambies después

4. **Dominio:** El `LOCAL_DOMAIN` NO puede cambiarse después de la configuración inicial sin perder datos de federación

5. **Backups:** Configura backups automáticos de:
   - PostgreSQL (base de datos)
   - MinIO (archivos multimedia)
   - `.env.production` (configuración)

6. **Actualizaciones:** Siempre ejecuta migraciones antes de actualizar:
   ```bash
   bundle exec rails db:migrate
   ```

7. **Monitoreo:** Revisa regularmente:
   - Logs de los servicios
   - Uso de disco (especialmente MinIO y PostgreSQL)
   - Uso de RAM
   - Cola de trabajos de Sidekiq

---

## 🆘 Soporte y Recursos

- **Documentación Oficial:** https://docs.joinmastodon.org/
- **GitHub:** https://github.com/mastodon/mastodon
- **Comunidad:** https://discourse.joinmastodon.org/
- **Este Repositorio:** git@github.com:ideasdevops/mastodon-deploy-for-easypanel.git

---

**¡Todo listo para desplegar Mastodon en EasyPanel! 🐘🚀**
