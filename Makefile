# ============================================
# Makefile para Mastodon en EasyPanel
# ============================================
# Comandos útiles para gestionar tu instancia de Mastodon

.PHONY: help install start stop restart logs status shell db-backup db-restore clean update admin

# Configuración
COMPOSE_FILE := docker-compose.easypanel.yml
PROJECT_NAME := mastodon

# Colores para output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[1;33m
NC := \033[0m # No Color

help: ## Muestra esta ayuda
	@echo ""
	@echo "$(BLUE)════════════════════════════════════════$(NC)"
	@echo "$(BLUE)  Mastodon - Comandos Disponibles$(NC)"
	@echo "$(BLUE)════════════════════════════════════════$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2}'
	@echo ""

install: ## Ejecuta el instalador automático
	@echo "$(BLUE)🚀 Iniciando instalación de Mastodon...$(NC)"
	@bash setup-mastodon.sh

start: ## Inicia todos los servicios
	@echo "$(GREEN)▶️  Iniciando servicios...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) up -d
	@echo "$(GREEN)✅ Servicios iniciados$(NC)"

stop: ## Detiene todos los servicios
	@echo "$(YELLOW)⏸️  Deteniendo servicios...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) stop
	@echo "$(YELLOW)✅ Servicios detenidos$(NC)"

down: ## Detiene y elimina todos los contenedores
	@echo "$(YELLOW)⏬ Deteniendo y eliminando contenedores...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) down
	@echo "$(YELLOW)✅ Contenedores eliminados$(NC)"

restart: ## Reinicia todos los servicios
	@echo "$(YELLOW)🔄 Reiniciando servicios...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) restart
	@echo "$(GREEN)✅ Servicios reiniciados$(NC)"

restart-web: ## Reinicia solo el servicio web
	@docker-compose -f $(COMPOSE_FILE) restart web

restart-streaming: ## Reinicia solo el servicio streaming
	@docker-compose -f $(COMPOSE_FILE) restart streaming

restart-sidekiq: ## Reinicia solo Sidekiq
	@docker-compose -f $(COMPOSE_FILE) restart sidekiq

logs: ## Muestra logs de todos los servicios
	@docker-compose -f $(COMPOSE_FILE) logs -f

logs-web: ## Muestra logs del servicio web
	@docker-compose -f $(COMPOSE_FILE) logs -f web

logs-streaming: ## Muestra logs del servicio streaming
	@docker-compose -f $(COMPOSE_FILE) logs -f streaming

logs-sidekiq: ## Muestra logs de Sidekiq
	@docker-compose -f $(COMPOSE_FILE) logs -f sidekiq

logs-db: ## Muestra logs de PostgreSQL
	@docker-compose -f $(COMPOSE_FILE) logs -f db

status: ## Muestra el estado de todos los servicios
	@echo "$(BLUE)📊 Estado de los servicios:$(NC)"
	@docker-compose -f $(COMPOSE_FILE) ps

shell: ## Abre una shell en el contenedor web
	@docker-compose -f $(COMPOSE_FILE) exec web /bin/bash

shell-db: ## Abre una shell de PostgreSQL
	@docker exec -it mastodon-db psql -U mastodon -d mastodon_production

console: ## Abre la consola de Rails
	@docker-compose -f $(COMPOSE_FILE) exec web bundle exec rails console

# Gestión de Base de Datos
db-migrate: ## Ejecuta las migraciones de base de datos
	@echo "$(BLUE)🗄️  Ejecutando migraciones...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) run --rm web bundle exec rails db:migrate
	@echo "$(GREEN)✅ Migraciones completadas$(NC)"

db-rollback: ## Revierte la última migración
	@docker-compose -f $(COMPOSE_FILE) run --rm web bundle exec rails db:rollback

db-backup: ## Crea un backup de la base de datos
	@echo "$(BLUE)💾 Creando backup de la base de datos...$(NC)"
	@mkdir -p backups
	@docker exec mastodon-db pg_dump -U mastodon mastodon_production > backups/backup_$(shell date +%Y%m%d_%H%M%S).sql
	@echo "$(GREEN)✅ Backup creado en backups/$(NC)"

db-restore: ## Restaura un backup de base de datos (especifica FILE=backup.sql)
	@if [ -z "$(FILE)" ]; then \
		echo "$(YELLOW)❌ Especifica el archivo: make db-restore FILE=backup.sql$(NC)"; \
		exit 1; \
	fi
	@echo "$(YELLOW)⚠️  Restaurando backup: $(FILE)$(NC)"
	@docker exec -i mastodon-db psql -U mastodon mastodon_production < $(FILE)
	@echo "$(GREEN)✅ Backup restaurado$(NC)"

# Gestión de Usuarios
admin-create: ## Crea un nuevo usuario administrador
	@read -p "Nombre de usuario: " username; \
	read -p "Email: " email; \
	docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl accounts create \
		$$username --email $$email --confirmed --role Owner

admin-password: ## Resetea la contraseña de un usuario
	@read -p "Nombre de usuario: " username; \
	docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl accounts modify $$username --reset-password

admin-promote: ## Promociona un usuario a administrador
	@read -p "Nombre de usuario: " username; \
	docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl accounts modify $$username --role Admin

admin-demote: ## Remueve privilegios de administrador
	@read -p "Nombre de usuario: " username; \
	docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl accounts modify $$username --role User

# Mantenimiento
clean-media: ## Limpia archivos multimedia antiguos (más de 7 días)
	@echo "$(YELLOW)🧹 Limpiando archivos multimedia antiguos...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl media remove --days=7
	@echo "$(GREEN)✅ Limpieza completada$(NC)"

clean-previews: ## Limpia vistas previas de enlaces antiguos (más de 7 días)
	@echo "$(YELLOW)🧹 Limpiando vistas previas antiguos...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl preview_cards remove --days=7
	@echo "$(GREEN)✅ Limpieza completada$(NC)"

clean-cache: ## Limpia la caché de Redis
	@echo "$(YELLOW)🧹 Limpiando caché...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl cache clear
	@echo "$(GREEN)✅ Caché limpiada$(NC)"

clean-all: clean-media clean-previews clean-cache ## Ejecuta todas las tareas de limpieza
	@echo "$(GREEN)✅ Limpieza completa finalizada$(NC)"

# Búsqueda
search-deploy: ## Despliega/actualiza índices de Elasticsearch
	@echo "$(BLUE)🔍 Desplegando índices de búsqueda...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl search deploy
	@echo "$(GREEN)✅ Índices actualizados$(NC)"

search-reindex: ## Reindexa todo el contenido
	@echo "$(BLUE)🔍 Reindexando contenido...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) run --rm web bin/tootctl search deploy --reset
	@echo "$(GREEN)✅ Reindexación completada$(NC)"

# Actualización
update: ## Actualiza Mastodon a la última versión
	@echo "$(BLUE)⬆️  Actualizando Mastodon...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) pull
	@docker-compose -f $(COMPOSE_FILE) down
	@docker-compose -f $(COMPOSE_FILE) run --rm web bundle exec rails db:migrate
	@docker-compose -f $(COMPOSE_FILE) run --rm web bundle exec rails assets:precompile
	@docker-compose -f $(COMPOSE_FILE) up -d
	@echo "$(GREEN)✅ Actualización completada$(NC)"

# Assets
assets-precompile: ## Precompila los assets
	@echo "$(BLUE)🎨 Precompilando assets...$(NC)"
	@docker-compose -f $(COMPOSE_FILE) run --rm web bundle exec rails assets:precompile
	@echo "$(GREEN)✅ Assets precompilados$(NC)"

assets-clean: ## Limpia assets antiguos
	@docker-compose -f $(COMPOSE_FILE) run --rm web bundle exec rails assets:clean

# MinIO
minio-console: ## Muestra la URL de la consola de MinIO
	@echo "$(BLUE)📦 Consola de MinIO:$(NC)"
	@echo "  URL: http://localhost:9001"
	@echo "  Usuario: mastodon"
	@echo "  Contraseña: (ver docker-compose.easypanel.yml)"

# Diagnóstico
health-check: ## Verifica el estado de salud de los servicios
	@echo "$(BLUE)🏥 Verificando salud de los servicios...$(NC)"
	@echo ""
	@echo "Web:"
	@curl -s http://localhost:3000/health || echo "  ❌ No responde"
	@echo ""
	@echo "Streaming:"
	@curl -s http://localhost:4000/api/v1/streaming/health || echo "  ❌ No responde"
	@echo ""

stats: ## Muestra estadísticas de uso de recursos
	@docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}"

# Limpieza completa (¡CUIDADO!)
purge: ## ⚠️  ELIMINA TODO (contenedores, volúmenes y datos)
	@echo "$(YELLOW)⚠️  ADVERTENCIA: Esto eliminará TODOS los datos de Mastodon$(NC)"
	@read -p "¿Estás seguro? Escribe 'DELETE' para confirmar: " confirm; \
	if [ "$$confirm" = "DELETE" ]; then \
		docker-compose -f $(COMPOSE_FILE) down -v; \
		rm -rf postgres14/ redis/ elasticsearch/ public/system/ minio/; \
		echo "$(GREEN)✅ Todo eliminado$(NC)"; \
	else \
		echo "$(BLUE)Operación cancelada$(NC)"; \
	fi

# Info
info: ## Muestra información de la instalación
	@echo ""
	@echo "$(BLUE)════════════════════════════════════════$(NC)"
	@echo "$(BLUE)  Información de Mastodon$(NC)"
	@echo "$(BLUE)════════════════════════════════════════$(NC)"
	@echo ""
	@echo "  Versión de Docker: $$(docker --version)"
	@echo "  Docker Compose: $$(docker-compose --version)"
	@echo ""
	@echo "  Servicios configurados:"
	@echo "    - PostgreSQL (puerto 5432)"
	@echo "    - Redis (puerto 6379)"
	@echo "    - Elasticsearch (puerto 9200)"
	@echo "    - MinIO (puertos 9000, 9001)"
	@echo "    - Mastodon Web (puerto 3000)"
	@echo "    - Mastodon Streaming (puerto 4000)"
	@echo "    - Mastodon Sidekiq"
	@echo ""

# Default
.DEFAULT_GOAL := help
