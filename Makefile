# mroffice Makefile - thin entry point: help + orchestration exports.
# Variables and verbs live per subject in make/*.mk:
#   runtime.mk = engine detection + inspection (doctor/ps/status)
#   nextcloud.mk = AIO/TLS configuration (lifecycle verbs take STACK=nextcloud)
#   paperless.mk = paperless stack vars + verbs
#   ops.mk = lifecycle, storage, backup/restore, deploy
#   integration.mk = smoke/integration checks, test, lint

# Shared cross-project port allocation (sibling workspace hub).
-include ../workspace/ports.mk

-include make/runtime.mk
-include make/nextcloud.mk
-include make/paperless.mk
-include make/ops.mk
-include make/integration.mk

.DEFAULT_GOAL := help

-include .env
-include config/.secrets.env

export RUNTIME COMPOSE PROFILE ENV HOST STACK DATA_ROOT BACKUP_TARGET FORCE SERVICE FILE BACKUP COMPOSE_PROJECT_NAME
export AIO_PORT APACHE_PORT APACHE_IP_BINDING NEXTCLOUD_ADMIN_USER NEXTCLOUD_DATADIR NEXTCLOUD_DOMAIN COLLABORA_DOMAIN SKIP_DOMAIN_VALIDATION TLS_MODE NEXTCLOUD_FQDN TLS_LAN_IP TLS_LAN_PORT NEXTCLOUD_AIO_MASTERCONTAINER_IMAGE AIO_COMMUNITY_CONTAINERS DOCKER_SOCKET_PATH
export PAPERLESS_PORT PAPERLESS_ADMIN_USER PAPERLESS_URL PAPERLESS_ALLOWED_HOSTS PAPERLESS_CONSUME_DIR PAPERLESS_MEDIA_DIR PAPERLESS_DATA_DIR PAPERLESS_EXPORT_DIR PAPERLESS_DBDIR PAPERLESS_OCR_LANGUAGE PAPERLESS_OCR_LANGUAGES PAPERLESS_CONSUMER_DELETE_DUPLICATES POSTGRES_DB POSTGRES_USER USERMAP_UID USERMAP_GID TZ PAPERLESS_DOMAIN PGADMIN_PORT PGADMIN_DEFAULT_EMAIL PAPERLESS_AI_ENABLED PAPERLESS_AI_BACKEND PAPERLESS_AI_LLM_ENDPOINT PAPERLESS_AI_LLM_MODEL PAPERLESS_AI_EMBEDDINGS_BACKEND PAPERLESS_AI_EMBEDDINGS_ENDPOINT PAPERLESS_AI_EMBEDDINGS_MODEL OLLAMA_KEEP_ALIVE
export INTEGRATION_MODE PAPERLESS_API_URL NEXTCLOUD_PAPERLESS_SHARE

.PHONY: help doctor init config up down restart ps status storage logs consume admin shell ai-up pull update backup restore smoke test lint deploy paperless-check integration-check clean dev

## help: List targets and current variable values, grouped by subject
help:
	@echo "mroffice - reproducible, self-hosted office and document stack"
	@echo ""
	@echo "Engine [make/runtime.mk] (auto-detected working daemon when unset):"
	@echo "  RUNTIME=$(RUNTIME) (podman|docker)  COMPOSE=$(COMPOSE)"
	@echo "Nextcloud [make/nextcloud.mk] (lifecycle verbs take STACK=nextcloud):"
	@echo "  AIO_PORT=$(AIO_PORT)  APACHE_PORT=$(APACHE_PORT)"
	@echo "  NEXTCLOUD_FQDN=$(NEXTCLOUD_FQDN) (public; else LAN https on $(TLS_LAN_IP):$(TLS_LAN_PORT))"
	@echo "Paperless [make/paperless.mk]:"
	@echo "  PAPERLESS_PORT=$(PAPERLESS_PORT)  PAPERLESS_URL=$(PAPERLESS_URL)"
	@echo "  PGADMIN_PORT=$(PGADMIN_PORT) ($(PGADMIN_DEFAULT_EMAIL))"
	@echo "Operations [make/ops.mk]:"
	@echo "  PROFILE=$(PROFILE) (local|single-host|split-host)  ENV=$(ENV) (dev|prod)"
	@echo "  HOST=$(HOST) (local|<ssh-target>)  STACK=$(STACK) (all|nextcloud|paperless)"
	@echo "  DATA_ROOT=$(DATA_ROOT)  BACKUP_TARGET=$(BACKUP_TARGET)"
	@echo "  FORCE=$(FORCE) (1 = confirm destructive)  SERVICE=$(SERVICE) (logs filter)"
	@echo "  FILE=$(FILE) (consume input)  BACKUP=$(BACKUP) (restore source)"
	@echo "  COMPOSE_PROJECT_NAME=$(COMPOSE_PROJECT_NAME)"
	@echo "Integration [make/integration.mk]:"
	@echo "  INTEGRATION_MODE=$(INTEGRATION_MODE)  PAPERLESS_API_URL=$(PAPERLESS_API_URL)"
	@echo ""
	@echo "Targets:"
	@grep -hE '^## ' $(MAKEFILE_LIST) | sed -e 's/^## //' | sort
