# ⚡ Guía Rápida de Despliegue - Mastodon en EasyPanel

## 📋 Checklist de Pre-requisitos

- [ ] Servidor con Docker y Docker Compose instalados
- [ ] EasyPanel instalado y configurado
- [ ] Dominio propio (ej: mastodon.tudominio.com)
- [ ] DNS configurado apuntando al servidor
- [ ] Acceso SSH al servidor
- [ ] Mínimo 8GB RAM, 4 CPU cores, 50GB disco

## 🚀 Despliegue en 5 Pasos

### PASO 1: Preparación (5 minutos)

```bash
# Clonar repositorio
git clone git@github.com:ideasdevops/mastodon-deploy-for-easypanel.git
cd mastodon-deploy-for-easypanel

# Copiar archivo de configuración
cp .env.production.easypanel .env.production
```

**Editar `.env.production`:**
- [ ] Cambiar `LOCAL_DOMAIN` a tu dominio
- [ ] Cambiar contraseñas de DB y MinIO

### PASO 2: Generar Secretos (10 minutos)

```bash
# SECRET_KEY_BASE (ejecutar 2 veces)
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails secret

# Claves de cifrado
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bin/rails db:encryption:init

# VAPID keys
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails mastodon:webpush:generate_vapid_key
```

**Copiar todas las salidas a `.env.production`**

### PASO 3: Iniciar Infraestructura (15 minutos)

```bash
# Iniciar servicios base
docker-compose -f docker-compose.easypanel.yml up -d db redis minio

# Esperar 30 segundos
sleep 30

# Crear base de datos
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:create

# Ejecutar migraciones
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:migrate

# Precompilar assets
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails assets:precompile
```

**Configurar MinIO:**
- [ ] Acceder a http://tu-servidor:9001
- [ ] Login: mastodon / mastodon_minio_password
- [ ] Crear bucket: `mastodon`
- [ ] Configurar como público

### PASO 4: Crear Admin y Servicios (5 minutos)

```bash
# Crear usuario administrador
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts create \
  admin --email admin@tudominio.com --confirmed --role Owner

# Guardar la contraseña que aparece en pantalla

# Si usas Elasticsearch
docker-compose -f docker-compose.easypanel.yml up -d elasticsearch
sleep 60
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl search deploy

# Iniciar todos los servicios
docker-compose -f docker-compose.easypanel.yml up -d
```

### PASO 5: Configurar Reverse Proxy (10 minutos)

**En EasyPanel:**

1. **Crear proxy para Web:**
   - Dominio: `mastodon.tudominio.com`
   - Target: `mastodon-web:3000`
   - SSL: Habilitado (Let's Encrypt)

2. **Crear proxy para Streaming:**
   - Dominio: `mastodon.tudominio.com`
   - Path: `/api/v1/streaming`
   - Target: `mastodon-streaming:4000`
   - SSL: Habilitado
   - **WebSocket: Habilitado** ⚠️ IMPORTANTE

**Verificación:**
- [ ] Acceder a https://mastodon.tudominio.com
- [ ] Login con credenciales del admin
- [ ] Verificar que la UI carga correctamente

## ✅ Verificación Post-Despliegue

```bash
# Ver estado de todos los servicios
docker-compose -f docker-compose.easypanel.yml ps

# Todos deben estar "healthy" o "running"

# Verificar logs si algo falla
docker-compose -f docker-compose.easypanel.yml logs -f [servicio]
```

## 🔧 Configuración Inicial en Web UI

1. **Login:** https://mastodon.tudominio.com
2. **Menú → Preferencias → Administración**
3. **Configurar:**
   - [ ] Información del servidor
   - [ ] Descripción y reglas
   - [ ] Registros (habilitar/deshabilitar)
   - [ ] Políticas de moderación

## 📊 Comandos Útiles

```bash
# Ver logs
make logs

# Ver estado
make status

# Reiniciar servicios
make restart

# Backup de base de datos
make db-backup

# Limpiar medios antiguos
make clean-media

# Ver ayuda
make help
```

## 🐛 Troubleshooting Rápido

### Servicios no inician
```bash
docker-compose -f docker-compose.easypanel.yml logs -f
```

### Error de base de datos
```bash
docker exec mastodon-db psql -U mastodon -d mastodon_production -c "SELECT 1;"
```

### Error con archivos
- Verificar MinIO: http://servidor:9001
- Verificar bucket `mastodon` existe
- Verificar credenciales en .env.production

### WebSocket no funciona
- Verificar que el proxy tiene WebSocket habilitado
- Verificar que el path `/api/v1/streaming` está configurado
- Verificar headers de upgrade en proxy

## 🎯 Próximos Pasos

1. **Configurar SMTP** para envío de correos
2. **Configurar backups automáticos**
3. **Ajustar políticas de registro**
4. **Personalizar apariencia**
5. **Configurar federación**
6. **Invitar usuarios**

## 📚 Documentación Completa

- [Guía Completa de Despliegue](EASYPANEL_DEPLOYMENT_GUIDE.md)
- [Servicios Requeridos](SERVICIOS_REQUERIDOS.md)
- [README](README_EASYPANEL.md)

## 🆘 Necesitas Ayuda?

- Documentación oficial: https://docs.joinmastodon.org/
- Comunidad: https://discourse.joinmastodon.org/
- GitHub Issues: https://github.com/ideasdevops/mastodon-deploy-for-easypanel/issues

---

## ⏱️ Tiempo Total Estimado: 45-60 minutos

**¡Tu instancia de Mastodon estará lista para usar! 🐘✨**
