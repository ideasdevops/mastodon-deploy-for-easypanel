# 🐘 Guía de Despliegue de Mastodon en EasyPanel

## 📋 Índice
- [Servicios Requeridos](#servicios-requeridos)
- [Requisitos Previos](#requisitos-previos)
- [Guía de Instalación](#guía-de-instalación)
- [Configuración Inicial](#configuración-inicial)
- [Comandos Útiles](#comandos-útiles)
- [Solución de Problemas](#solución-de-problemas)

---

## 🔧 Servicios Requeridos

Mastodon requiere los siguientes servicios para funcionar correctamente. Todos corren en contenedores Docker independientes:

### 1. **PostgreSQL** (Base de datos principal) 
- **Imagen:** `postgres:16-alpine`
- **Puerto:** 5432
- **Volumen:** Datos persistentes de la base de datos
- **Recursos:** Mínimo 512MB RAM
- **Descripción:** Almacena usuarios, posts, relaciones y toda la información crítica

### 2. **Redis** (Caché y cola de trabajos)
- **Imagen:** `redis:7-alpine`
- **Puerto:** 6379
- **Volumen:** Datos persistentes de Redis
- **Recursos:** Mínimo 256MB RAM
- **Descripción:** Gestiona caché, sesiones y colas de Sidekiq

### 3. **Elasticsearch** (Búsqueda - OPCIONAL pero recomendado)
- **Imagen:** `docker.elastic.co/elasticsearch/elasticsearch:8.15.0`
- **Puerto:** 9200
- **Volumen:** Índices de búsqueda
- **Recursos:** Mínimo 1GB RAM (recomendado 2GB)
- **Descripción:** Proporciona búsqueda de texto completo avanzada en posts y hashtags

### 4. **MinIO** (Almacenamiento de archivos - Alternativa a S3)
- **Imagen:** `minio/minio:latest`
- **Puertos:** 9000 (API), 9001 (Consola Web)
- **Volumen:** Almacenamiento de medios
- **Recursos:** Mínimo 512MB RAM
- **Descripción:** Almacena imágenes, videos, avatares y archivos multimedia
- **Alternativa:** Puedes usar AWS S3, DigitalOcean Spaces, Wasabi, etc.

### 5. **Mastodon Web** (Aplicación web principal)
- **Imagen:** `ghcr.io/mastodon/mastodon:v4.5.7`
- **Puerto:** 3000
- **Volumen:** Sistema de archivos público
- **Recursos:** Mínimo 1GB RAM (recomendado 2GB)
- **Descripción:** Interfaz web y API REST principal

### 6. **Mastodon Streaming** (Servicio de streaming en tiempo real)
- **Imagen:** `ghcr.io/mastodon/mastodon-streaming:v4.5.7`
- **Puerto:** 4000
- **Recursos:** Mínimo 512MB RAM
- **Descripción:** Proporciona actualizaciones en tiempo real mediante WebSockets

### 7. **Mastodon Sidekiq** (Procesador de trabajos en segundo plano)
- **Imagen:** `ghcr.io/mastodon/mastodon:v4.5.7`
- **Volumen:** Sistema de archivos público (compartido con web)
- **Recursos:** Mínimo 1GB RAM (recomendado 2GB)
- **Descripción:** Procesa correos, notificaciones, federación y tareas programadas

---

## 💻 Requisitos Previos

### Requisitos del Sistema
- **CPU:** Mínimo 2 cores (recomendado 4 cores)
- **RAM:** Mínimo 4GB (recomendado 8GB)
- **Almacenamiento:** Mínimo 20GB SSD (crece con el contenido)
- **Sistema Operativo:** Linux (Ubuntu 22.04+ recomendado)

### Software Necesario
- Docker Engine 20.10+
- Docker Compose v2.0+
- EasyPanel instalado y configurado
- Dominio propio con acceso a configuración DNS

### DNS y Certificados SSL
- Un dominio apuntando a tu servidor (ej: `mastodon.tudominio.com`)
- Certificado SSL/TLS configurado (EasyPanel puede usar Let's Encrypt automáticamente)

---

## 🚀 Guía de Instalación

### Paso 1: Clonar el Repositorio

```bash
git clone git@github.com:ideasdevops/mastodon-deploy-for-easypanel.git
cd mastodon-deploy-for-easypanel
```

### Paso 2: Configurar Variables de Entorno

1. Copia el archivo de ejemplo:
```bash
cp .env.production.easypanel .env.production
```

2. Edita el archivo `.env.production` y configura:
   - `LOCAL_DOMAIN`: Tu dominio (ej: `mastodon.tudominio.com`)
   - Contraseñas de base de datos
   - Credenciales de MinIO

### Paso 3: Generar Secretos

**Generar SECRET_KEY_BASE y OTP_SECRET:**
```bash
# Ejecutar este comando 2 veces para obtener 2 secretos diferentes
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails secret
```

**Generar claves de cifrado:**
```bash
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bin/rails db:encryption:init
```

Copia la salida completa al archivo `.env.production`:
- `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`
- `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT`
- `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`

**Generar claves VAPID para Web Push:**
```bash
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails mastodon:webpush:generate_vapid_key
```

### Paso 4: Iniciar los Servicios de Infraestructura

Primero, inicia solo la base de datos y Redis:

```bash
docker-compose -f docker-compose.easypanel.yml up -d db redis minio
```

Espera unos 30 segundos para que los servicios estén listos.

### Paso 5: Crear el Bucket en MinIO

1. Accede a la consola de MinIO: `http://tu-servidor:9001`
2. Login con las credenciales configuradas en docker-compose:
   - Usuario: `mastodon`
   - Contraseña: `mastodon_minio_password` (o la que configuraste)
3. Crea un bucket llamado `mastodon`
4. Configura el bucket como público (Access Policy: Public)

### Paso 6: Inicializar la Base de Datos

```bash
# Crear la base de datos
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:create

# Ejecutar migraciones
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:migrate

# Precompilar assets
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails assets:precompile
```

### Paso 7: Crear Usuario Administrador

```bash
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts create \
  admin \
  --email admin@tudominio.com \
  --confirmed \
  --role Owner
```

**Importante:** Guarda la contraseña generada que aparece en la salida.

### Paso 8: Iniciar Elasticsearch (Opcional)

```bash
docker-compose -f docker-compose.easypanel.yml up -d elasticsearch
```

Espera que Elasticsearch esté listo (30-60 segundos) y luego crea los índices:

```bash
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl search deploy
```

### Paso 9: Iniciar Todos los Servicios

```bash
docker-compose -f docker-compose.easypanel.yml up -d
```

### Paso 10: Verificar el Estado

```bash
docker-compose -f docker-compose.easypanel.yml ps
```

Todos los servicios deben estar en estado "healthy" o "running".

### Paso 11: Configurar Reverse Proxy en EasyPanel

En EasyPanel, configura un reverse proxy para:
- `mastodon.tudominio.com` → puerto 3000 (web)
- `mastodon.tudominio.com/api/v1/streaming` → puerto 4000 (streaming)

Configura SSL/TLS con Let's Encrypt.

---

## 📝 Configuración Inicial

### Acceder a tu Instancia

1. Abre `https://mastodon.tudominio.com`
2. Inicia sesión con las credenciales del administrador
3. Ve a **Preferencias → Administración**

### Configuraciones Recomendadas

1. **Información del Servidor:**
   - Nombre de la instancia
   - Descripción corta
   - Reglas de la comunidad

2. **Registros:**
   - Habilitar/deshabilitar registros públicos
   - Configurar aprobación manual si es necesario

3. **Federación:**
   - Configurar lista de servidores bloqueados/permitidos
   - Configurar políticas de moderación

4. **Correo Electrónico:**
   - Verificar que el SMTP funciona enviando un correo de prueba

---

## 🔨 Comandos Útiles

### Gestión de Usuarios

```bash
# Crear un nuevo usuario
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts create \
  username \
  --email email@example.com \
  --confirmed

# Hacer a un usuario administrador
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts modify username --role Admin

# Restablecer contraseña
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts modify username --reset-password
```

### Mantenimiento

```bash
# Limpiar caché de medios antiguos (más de 7 días)
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl media remove --days=7

# Limpiar vistas previas de enlaces antiguos (más de 7 días)
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl preview_cards remove --days=7

# Vaciar caché de Redis
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl cache clear
```

### Actualización

```bash
# Detener servicios
docker-compose -f docker-compose.easypanel.yml down

# Actualizar imágenes
docker-compose -f docker-compose.easypanel.yml pull

# Ejecutar migraciones
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:migrate

# Precompilar assets
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails assets:precompile

# Reiniciar servicios
docker-compose -f docker-compose.easypanel.yml up -d
```

### Backup

```bash
# Backup de PostgreSQL
docker exec mastodon-db pg_dump -U mastodon mastodon_production > backup_$(date +%Y%m%d).sql

# Backup de archivos de MinIO
docker exec mastodon-minio mc mirror /data/mastodon /backup/minio
```

---

## 🩹 Solución de Problemas

### Los servicios no inician

1. Verifica los logs:
```bash
docker-compose -f docker-compose.easypanel.yml logs -f [servicio]
```

2. Verifica que los puertos no estén en uso:
```bash
netstat -tulpn | grep -E '3000|4000|5432|6379|9000|9200'
```

### Error de conexión a la base de datos

1. Verifica que PostgreSQL esté corriendo:
```bash
docker-compose -f docker-compose.easypanel.yml ps db
```

2. Verifica las credenciales en `.env.production`
3. Prueba la conexión:
```bash
docker exec mastodon-db psql -U mastodon -d mastodon_production -c "SELECT 1;"
```

### Error con archivos multimedia

1. Verifica que MinIO esté corriendo
2. Verifica que el bucket `mastodon` existe y es público
3. Verifica las credenciales de S3 en `.env.production`

### Búsqueda no funciona

1. Verifica que Elasticsearch esté corriendo y saludable
2. Reconstruye los índices:
```bash
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl search deploy
```

### Los correos no se envían

1. Verifica la configuración SMTP en `.env.production`
2. Prueba el envío:
```bash
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails console
# En la consola:
# UserMailer.welcome(User.first).deliver_now
```

### Rendimiento lento

1. Verifica los recursos del servidor:
```bash
docker stats
```

2. Aumenta los recursos en docker-compose si es necesario
3. Considera actualizar el hardware del servidor

---

## 📚 Recursos Adicionales

- [Documentación Oficial de Mastodon](https://docs.joinmastodon.org/)
- [Guía de Administración](https://docs.joinmastodon.org/admin/setup/)
- [Configuración Avanzada](https://docs.joinmastodon.org/admin/config/)
- [EasyPanel Documentation](https://easypanel.io/docs)

---

## 🔒 Seguridad

### Recomendaciones de Seguridad

1. **Firewall:** Abre solo los puertos necesarios (80, 443)
2. **SSL/TLS:** Usa siempre HTTPS en producción
3. **Backups:** Configura backups automáticos diarios
4. **Actualizaciones:** Mantén Mastodon y todos los servicios actualizados
5. **Monitoreo:** Configura alertas para caídas de servicios
6. **Secretos:** Nunca compartas tus secretos o claves
7. **Contraseñas:** Usa contraseñas fuertes y únicas

### Checklist de Seguridad

- [ ] Certificado SSL/TLS configurado
- [ ] Firewall configurado correctamente
- [ ] Contraseñas de base de datos cambiadas
- [ ] Secretos generados y únicos
- [ ] Backups automáticos configurados
- [ ] Monitoreo de logs activo
- [ ] Límites de registro configurados
- [ ] Políticas de moderación definidas

---

## 📊 Monitoreo

### Verificar salud de los servicios

```bash
# Ver todos los servicios
docker-compose -f docker-compose.easypanel.yml ps

# Verificar salud específica
curl http://localhost:3000/health
curl http://localhost:4000/api/v1/streaming/health
```

### Métricas importantes

- **CPU y RAM:** Monitorear con `docker stats`
- **Espacio en disco:** Especialmente en volúmenes de PostgreSQL y MinIO
- **Logs:** Revisar regularmente logs de errores
- **Federación:** Verificar que la federación con otras instancias funciona

---

## 🎉 ¡Listo!

Tu instancia de Mastodon debería estar funcionando correctamente. Recuerda:

1. Hacer backups regulares
2. Mantener el software actualizado
3. Monitorear el uso de recursos
4. Moderar tu comunidad activamente
5. Unirte a la comunidad de administradores de Mastodon

**¡Disfruta de tu propia instancia de Mastodon! 🐘**
