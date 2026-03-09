#!/bin/bash

# =========================================================
# Script de Inicialización de Mastodon para EasyPanel
# =========================================================
# Este script automatiza la configuración inicial de Mastodon
# =========================================================

set -e

# Colores para mensajes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Función para imprimir mensajes
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_header() {
    echo ""
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo -e "${CYAN}  $1${NC}"
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo ""
}

# Verificar que Docker está instalado
check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker no está instalado. Por favor, instala Docker primero."
        exit 1
    fi
    print_success "Docker detectado: $(docker --version)"
}

# Verificar que Docker Compose está instalado
check_docker_compose() {
    if ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose no está instalado. Por favor, instala Docker Compose primero."
        exit 1
    fi
    print_success "Docker Compose detectado: $(docker-compose --version)"
}

# Crear archivo .env.production si no existe
create_env_file() {
    if [ -f .env.production ]; then
        print_warning "El archivo .env.production ya existe."
        read -p "¿Deseas sobrescribirlo? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Usando el archivo .env.production existente."
            return
        fi
    fi
    
    print_info "Copiando plantilla de configuración..."
    cp .env.production.easypanel .env.production
    print_success "Archivo .env.production creado."
}

# Solicitar configuración básica
configure_basic_settings() {
    print_header "Configuración Básica"
    
    # Dominio
    read -p "Ingresa tu dominio (ej: mastodon.tudominio.com): " domain
    if [ -z "$domain" ]; then
        print_error "El dominio es obligatorio."
        exit 1
    fi
    
    # Email del administrador
    read -p "Ingresa el email del administrador: " admin_email
    if [ -z "$admin_email" ]; then
        print_error "El email del administrador es obligatorio."
        exit 1
    fi
    
    # Nombre de usuario del administrador
    read -p "Ingresa el nombre de usuario del administrador: " admin_username
    if [ -z "$admin_username" ]; then
        admin_username="admin"
    fi
    
    # Actualizar .env.production
    print_info "Actualizando configuración en .env.production..."
    sed -i "s/LOCAL_DOMAIN=.*/LOCAL_DOMAIN=${domain}/" .env.production
    sed -i "s/SMTP_FROM_ADDRESS=.*/SMTP_FROM_ADDRESS=notificaciones@${domain}/" .env.production
    
    print_success "Configuración básica guardada."
}

# Generar secretos
generate_secrets() {
    print_header "Generación de Secretos"
    
    print_info "Generando SECRET_KEY_BASE..."
    SECRET_KEY_BASE=$(docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails secret | tr -d '\r\n')
    
    print_info "Generando OTP_SECRET..."
    OTP_SECRET=$(docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails secret | tr -d '\r\n')
    
    print_info "Generando claves de cifrado..."
    ENCRYPTION_KEYS=$(docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bin/rails db:encryption:init 2>/dev/null | grep -E "ACTIVE_RECORD_ENCRYPTION" | tr -d '\r')
    
    DETERMINISTIC_KEY=$(echo "$ENCRYPTION_KEYS" | grep "DETERMINISTIC_KEY" | cut -d'=' -f2)
    KEY_DERIVATION_SALT=$(echo "$ENCRYPTION_KEYS" | grep "KEY_DERIVATION_SALT" | cut -d'=' -f2)
    PRIMARY_KEY=$(echo "$ENCRYPTION_KEYS" | grep "PRIMARY_KEY" | cut -d'=' -f2 | tail -n1)
    
    print_info "Generando claves VAPID..."
    VAPID_OUTPUT=$(docker run --rm -it ghcr.io/mastodon/mastodon:v4.5.7 bundle exec rails mastodon:webpush:generate_vapid_key 2>/dev/null | tr -d '\r')
    
    VAPID_PRIVATE_KEY=$(echo "$VAPID_OUTPUT" | grep "VAPID_PRIVATE_KEY" | cut -d'=' -f2)
    VAPID_PUBLIC_KEY=$(echo "$VAPID_OUTPUT" | grep "VAPID_PUBLIC_KEY" | cut -d'=' -f2)
    
    # Actualizar .env.production
    print_info "Guardando secretos en .env.production..."
    sed -i "s|SECRET_KEY_BASE=.*|SECRET_KEY_BASE=${SECRET_KEY_BASE}|" .env.production
    sed -i "s|OTP_SECRET=.*|OTP_SECRET=${OTP_SECRET}|" .env.production
    sed -i "s|ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=.*|ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=${DETERMINISTIC_KEY}|" .env.production
    sed -i "s|ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=.*|ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=${KEY_DERIVATION_SALT}|" .env.production
    sed -i "s|ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=.*|ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=${PRIMARY_KEY}|" .env.production
    sed -i "s|VAPID_PRIVATE_KEY=.*|VAPID_PRIVATE_KEY=${VAPID_PRIVATE_KEY}|" .env.production
    sed -i "s|VAPID_PUBLIC_KEY=.*|VAPID_PUBLIC_KEY=${VAPID_PUBLIC_KEY}|" .env.production
    
    print_success "Todos los secretos generados y guardados."
}

# Configurar SMTP (opcional)
configure_smtp() {
    print_header "Configuración de SMTP (Opcional)"
    
    read -p "¿Deseas configurar SMTP ahora? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Puedes configurar SMTP más tarde editando .env.production"
        return
    fi
    
    read -p "Servidor SMTP: " smtp_server
    read -p "Puerto SMTP [587]: " smtp_port
    smtp_port=${smtp_port:-587}
    read -p "Usuario SMTP: " smtp_login
    read -sp "Contraseña SMTP: " smtp_password
    echo
    
    sed -i "s|SMTP_SERVER=.*|SMTP_SERVER=${smtp_server}|" .env.production
    sed -i "s|SMTP_PORT=.*|SMTP_PORT=${smtp_port}|" .env.production
    sed -i "s|SMTP_LOGIN=.*|SMTP_LOGIN=${smtp_login}|" .env.production
    sed -i "s|SMTP_PASSWORD=.*|SMTP_PASSWORD=${smtp_password}|" .env.production
    
    print_success "Configuración SMTP guardada."
}

# Iniciar servicios de infraestructura
start_infrastructure() {
    print_header "Iniciando Servicios de Infraestructura"
    
    print_info "Iniciando PostgreSQL, Redis y MinIO..."
    docker-compose -f docker-compose.easypanel.yml up -d db redis minio
    
    print_info "Esperando que los servicios estén listos (30 segundos)..."
    sleep 30
    
    print_success "Servicios de infraestructura iniciados."
}

# Inicializar base de datos
init_database() {
    print_header "Inicializando Base de Datos"
    
    print_info "Creando base de datos..."
    docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:create
    
    print_info "Ejecutando migraciones..."
    docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails db:migrate
    
    print_info "Precompilando assets..."
    docker-compose -f docker-compose.easypanel.yml run --rm web bundle exec rails assets:precompile
    
    print_success "Base de datos inicializada."
}

# Crear usuario administrador
create_admin_user() {
    print_header "Creando Usuario Administrador"
    
    print_info "Creando usuario: ${admin_username}"
    ADMIN_PASSWORD=$(docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl accounts create \
        "$admin_username" \
        --email "$admin_email" \
        --confirmed \
        --role Owner 2>&1 | grep "New password" | cut -d':' -f2 | xargs)
    
    echo ""
    print_success "Usuario administrador creado exitosamente!"
    echo ""
    echo -e "${GREEN}══════════════════════════════════════════${NC}"
    echo -e "${GREEN}  CREDENCIALES DEL ADMINISTRADOR${NC}"
    echo -e "${GREEN}══════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Usuario:${NC} ${admin_username}"
    echo -e "${CYAN}  Email:${NC} ${admin_email}"
    echo -e "${CYAN}  Contraseña:${NC} ${ADMIN_PASSWORD}"
    echo -e "${GREEN}══════════════════════════════════════════${NC}"
    echo ""
    print_warning "¡IMPORTANTE! Guarda esta contraseña en un lugar seguro."
    echo ""
    
    # Guardar credenciales en un archivo
    echo "Usuario: ${admin_username}" > admin_credentials.txt
    echo "Email: ${admin_email}" >> admin_credentials.txt
    echo "Contraseña: ${ADMIN_PASSWORD}" >> admin_credentials.txt
    print_info "Credenciales guardadas en admin_credentials.txt"
}

# Configurar Elasticsearch (opcional)
setup_elasticsearch() {
    print_header "Configuración de Elasticsearch (Opcional)"
    
    read -p "¿Deseas habilitar Elasticsearch para búsqueda avanzada? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        sed -i "s|ES_ENABLED=.*|ES_ENABLED=false|" .env.production
        print_info "Elasticsearch deshabilitado."
        return
    fi
    
    print_info "Iniciando Elasticsearch..."
    docker-compose -f docker-compose.easypanel.yml up -d elasticsearch
    
    print_info "Esperando que Elasticsearch esté listo (60 segundos)..."
    sleep 60
    
    print_info "Creando índices de búsqueda..."
    docker-compose -f docker-compose.easypanel.yml run --rm web bin/tootctl search deploy
    
    print_success "Elasticsearch configurado."
}

# Iniciar todos los servicios
start_all_services() {
    print_header "Iniciando Todos los Servicios"
    
    print_info "Iniciando servicios de Mastodon..."
    docker-compose -f docker-compose.easypanel.yml up -d
    
    print_info "Esperando que los servicios estén listos (30 segundos)..."
    sleep 30
    
    print_success "Todos los servicios iniciados."
}

# Verificar estado de los servicios
check_services_status() {
    print_header "Estado de los Servicios"
    
    docker-compose -f docker-compose.easypanel.yml ps
}

# Mostrar información final
show_final_info() {
    print_header "🎉 ¡Instalación Completada!"
    
    echo ""
    echo -e "${GREEN}Tu instancia de Mastodon está lista!${NC}"
    echo ""
    echo -e "${CYAN}Próximos pasos:${NC}"
    echo ""
    echo "1. Configura tu reverse proxy en EasyPanel para:"
    echo "   - ${domain} → puerto 3000 (web)"
    echo "   - ${domain}/api/v1/streaming → puerto 4000 (streaming)"
    echo ""
    echo "2. Configura SSL/TLS con Let's Encrypt"
    echo ""
    echo "3. Accede a tu instancia en: https://${domain}"
    echo ""
    echo "4. Inicia sesión con las credenciales del administrador"
    echo ""
    echo "5. Ve a Preferencias → Administración para configurar tu instancia"
    echo ""
    echo -e "${CYAN}Comandos útiles:${NC}"
    echo ""
    echo "  Ver logs:"
    echo "    docker-compose -f docker-compose.easypanel.yml logs -f [servicio]"
    echo ""
    echo "  Reiniciar servicios:"
    echo "    docker-compose -f docker-compose.easypanel.yml restart"
    echo ""
    echo "  Detener servicios:"
    echo "    docker-compose -f docker-compose.easypanel.yml down"
    echo ""
    echo -e "${CYAN}Documentación:${NC}"
    echo "  - Guía completa: EASYPANEL_DEPLOYMENT_GUIDE.md"
    echo "  - README: README_EASYPANEL.md"
    echo ""
    print_success "¡Disfruta de tu instancia de Mastodon! 🐘"
    echo ""
}

# Main
main() {
    clear
    print_header "🐘 Instalador de Mastodon para EasyPanel"
    
    print_info "Este script configurará e instalará Mastodon automáticamente."
    echo ""
    read -p "¿Deseas continuar? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Instalación cancelada."
        exit 0
    fi
    
    # Ejecutar pasos de instalación
    check_docker
    check_docker_compose
    create_env_file
    configure_basic_settings
    generate_secrets
    configure_smtp
    start_infrastructure
    init_database
    create_admin_user
    setup_elasticsearch
    start_all_services
    check_services_status
    show_final_info
}

# Ejecutar script principal
main
