# Mastodon Deployment for EasyPanel

<div align="center">
  <img src="https://joinmastodon.org/logos/wordmark-black-text.svg" width="400" alt="Mastodon Logo">
</div>

<div align="center">

[![Docker](https://img.shields.io/badge/Docker-Ready-blue?logo=docker)](https://docker.com)
[![EasyPanel](https://img.shields.io/badge/EasyPanel-Compatible-green)](https://easypanel.io)
[![Mastodon](https://img.shields.io/badge/Mastodon-v4.5.7-563ACC?logo=mastodon)](https://joinmastodon.org)
[![License](https://img.shields.io/badge/License-AGPL--3.0-purple)](LICENSE)

</div>

## 📖 Descripción

Este repositorio contiene una configuración lista para producción de **Mastodon** optimizada para su despliegue en **EasyPanel** usando contenedores Docker independientes.

Mastodon es una plataforma de microblogging descentralizada, federada y de código abierto. Esta configuración incluye todos los servicios necesarios para ejecutar tu propia instancia de Mastodon.

## ✨ Características

- 🐳 **100% Dockerizado**: Todos los servicios en contenedores
- 🔧 **Fácil Configuración**: Archivo `.env` preconfigurado
- 📦 **Servicios Incluidos**: PostgreSQL, Redis, Elasticsearch, MinIO
- 🚀 **Listo para Producción**: Configuraciones optimizadas
- 🔒 **Seguro**: Health checks y mejores prácticas
- 📊 **Escalable**: Servicios independientes y escalables
- 🌐 **Completo**: Web, Streaming y Sidekiq separados

## 🏗️ Arquitectura

```
┌─────────────────────────────────────────────────────────┐
│                    EasyPanel / Docker                    │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │ Mastodon Web │  │   Streaming  │  │   Sidekiq    │ │
│  │   (Port 3000)│  │  (Port 4000) │  │  (Worker)    │ │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘ │
│         │                 │                  │          │
│  ┌──────┴──────────────────┴──────────────────┴──────┐ │
│  │                                                     │ │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────────┐   │ │
│  │  │PostgreSQL│  │  Redis   │  │Elasticsearch │   │ │
│  │  │(Port 5432)  │(Port 6379)  │(Port 9200)   │   │ │
│  │  └──────────┘  └──────────┘  └──────────────┘   │ │
│  │                                                     │ │
│  │  ┌──────────────────────────────────────────────┐ │ │
│  │  │          MinIO (S3 Compatible)               │ │ │
│  │  │      (Port 9000 API, 9001 Console)          │ │ │
│  │  └──────────────────────────────────────────────┘ │ │
│  └─────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────┘
```

## 📋 Servicios Incluidos

| Servicio | Descripción | Puerto | Recursos Mín. |
|----------|-------------|--------|---------------|
| **PostgreSQL** | Base de datos principal | 5432 | 512MB RAM |
| **Redis** | Caché y colas | 6379 | 256MB RAM |
| **Elasticsearch** | Búsqueda avanzada (opcional) | 9200 | 1GB RAM |
| **MinIO** | Almacenamiento S3 | 9000/9001 | 512MB RAM |
| **Mastodon Web** | Aplicación web y API | 3000 | 1GB RAM |
| **Mastodon Streaming** | WebSocket real-time | 4000 | 512MB RAM |
| **Mastodon Sidekiq** | Procesador de trabajos | - | 1GB RAM |

**Total recomendado:** 8GB RAM, 4 CPU cores, 20GB+ SSD

## 🚀 Inicio Rápido

### 1. Clonar el Repositorio

```bash
git clone git@github.com:ideasdevops/mastodon-deploy-for-easypanel.git
cd mastodon-deploy-for-easypanel
```

### 2. Configurar Variables de Entorno

```bash
cp .env.production.easypanel .env.production
# Edita .env.production con tus configuraciones
nano .env.production
```

### 3. Generar Secretos

```bash
# SECRET_KEY_BASE (ejecutar 2 veces)
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails secret

# Claves de cifrado
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bin/rails db:encryption:init

# VAPID keys
docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails mastodon:webpush:generate_vapid_key
```

### 4. Iniciar Servicios

```bash
# Iniciar infraestructura
docker-compose -f docker-compose.easypanel.yml up -d db redis minio

# Inicializar base de datos
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:create
docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:migrate

# Crear usuario admin
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts create \
  admin --email admin@tudominio.com --confirmed --role Owner

# Iniciar todos los servicios
docker-compose -f docker-compose.easypanel.yml up -d
```

### 5. Acceder a tu Instancia

Abre tu navegador en `https://mastodon.tudominio.com` e inicia sesión con las credenciales del administrador.

## 📚 Documentación Completa

Para instrucciones detalladas, consulta la **[Guía de Despliegue Completa](EASYPANEL_DEPLOYMENT_GUIDE.md)**.

La guía incluye:
- ✅ Requisitos del sistema
- ✅ Configuración paso a paso
- ✅ Comandos útiles de administración
- ✅ Solución de problemas
- ✅ Mejores prácticas de seguridad
- ✅ Guía de backup y recuperación
- ✅ Actualización de versiones

## 📁 Estructura de Archivos

```
.
├── docker-compose.easypanel.yml     # Configuración Docker Compose
├── .env.production.easypanel        # Plantilla de variables de entorno
├── EASYPANEL_DEPLOYMENT_GUIDE.md   # Guía completa de despliegue
├── README.md                        # Este archivo
├── Dockerfile                       # Dockerfile original de Mastodon
└── ... (otros archivos de Mastodon)
```

## 🔧 Configuración

### Variables de Entorno Principales

| Variable | Descripción | Ejemplo |
|----------|-------------|---------|
| `LOCAL_DOMAIN` | Tu dominio de Mastodon | `mastodon.tudominio.com` |
| `SECRET_KEY_BASE` | Secreto de Rails | Generado con `rails secret` |
| `DB_HOST` | Host de PostgreSQL | `db` |
| `REDIS_HOST` | Host de Redis | `redis` |
| `SMTP_SERVER` | Servidor de correo | `smtp.gmail.com` |
| `S3_ENABLED` | Habilitar almacenamiento S3 | `true` |

Ver [.env.production.easypanel](.env.production.easypanel) para la lista completa.

## 🛠️ Comandos Útiles

### Gestión de Usuarios

```bash
# Crear usuario
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts create \
  username --email email@example.com --confirmed

# Hacer admin
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts modify username --role Admin

# Reset password
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts modify username --reset-password
```

### Mantenimiento

```bash
# Limpiar medios antiguos
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl media remove --days=7

# Limpiar caché
docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl cache clear

# Ver logs
docker-compose -f docker-compose.easypanel.yml logs -f [servicio]
```

### Backup

```bash
# Backup de PostgreSQL
docker exec mastodon-db pg_dump -U mastodon mastodon_production > backup_$(date +%Y%m%d).sql

# Restaurar backup
docker exec -i mastodon-db psql -U mastodon mastodon_production < backup.sql
```

## 🔒 Seguridad

### Checklist de Seguridad

- [ ] SSL/TLS configurado (HTTPS)
- [ ] Firewall configurado (solo 80/443)
- [ ] Contraseñas fuertes y únicas
- [ ] Secretos generados y guardados
- [ ] Backups automáticos configurados
- [ ] Actualizaciones regulares programadas
- [ ] Monitoreo de logs activo
- [ ] Políticas de moderación definidas

## 📊 Requisitos del Sistema

### Mínimos
- **CPU:** 2 cores
- **RAM:** 4GB
- **Disco:** 20GB SSD
- **Red:** 100Mbps

### Recomendados
- **CPU:** 4+ cores
- **RAM:** 8GB+
- **Disco:** 50GB+ SSD
- **Red:** 1Gbps

## 🐛 Solución de Problemas

### Los servicios no inician

```bash
# Ver logs
docker-compose -f docker-compose.easypanel.yml logs -f

# Verificar estado
docker-compose -f docker-compose.easypanel.yml ps

# Reiniciar servicios
docker-compose -f docker-compose.easypanel.yml restart
```

### Error de base de datos

```bash
# Verificar conexión
docker exec mastodon-db psql -U mastodon -d mastodon_production -c "SELECT 1;"

# Reiniciar PostgreSQL
docker-compose -f docker-compose.easypanel.yml restart db
```

### Error con archivos multimedia

1. Verifica que MinIO esté corriendo
2. Accede a la consola: `http://tu-servidor:9001`
3. Verifica que el bucket `mastodon` existe
4. Verifica las credenciales en `.env.production`

Consulta la [Guía de Despliegue](EASYPANEL_DEPLOYMENT_GUIDE.md#solución-de-problemas) para más detalles.

## 📖 Recursos

- [Mastodon Official Docs](https://docs.joinmastodon.org/)
- [EasyPanel Documentation](https://easypanel.io/docs)
- [Docker Compose Reference](https://docs.docker.com/compose/)
- [Mastodon GitHub](https://github.com/mastodon/mastodon)

## 🤝 Contribuir

Las contribuciones son bienvenidas. Por favor:

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📄 Licencia

Este proyecto de configuración es de uso libre. Mastodon está licenciado bajo AGPL-3.0.

Ver [LICENSE](LICENSE) para más detalles.

## 🙏 Agradecimientos

- [Mastodon Team](https://joinmastodon.org/team) - Por crear una red social descentralizada increíble
- [EasyPanel](https://easypanel.io) - Por simplificar la gestión de contenedores
- Comunidad de desarrolladores de Mastodon

## 📞 Soporte

- **Issues:** [GitHub Issues](https://github.com/ideasdevops/mastodon-deploy-for-easypanel/issues)
- **Documentación:** [Guía de Despliegue](EASYPANEL_DEPLOYMENT_GUIDE.md)
- **Mastodon Docs:** [docs.joinmastodon.org](https://docs.joinmastodon.org/)

---

<div align="center">
  
**¿Te gusta el proyecto? Dale una ⭐ en GitHub!**

Made with ❤️ for the Fediverse

</div>
