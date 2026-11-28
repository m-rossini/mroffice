# Ops subject: stack lifecycle, storage, backup/restore, deploy.
# STACK selects the scope: all|nextcloud|paperless.

PROFILE ?= local
ENV ?= dev
HOST ?= local
STACK ?= all
DATA_ROOT ?= /srv/mroffice
BACKUP_TARGET ?= /var/backups/mroffice
FORCE ?= 0
SERVICE ?=
FILE ?=
BACKUP ?=
COMPOSE_PROJECT_NAME ?= mroffice

## init: Create config from template, generate secrets, create dirs
init:
	@bash scripts/ops/init.sh

## config: Render/validate configuration
config:
	@bash scripts/ops/config.sh

## up: Start the selected stack(s), idempotently
up:
	@bash scripts/ops/up.sh

## down: Stop containers; keep bind-mounted host directories untouched
down:
	@bash scripts/ops/down.sh

## restart: Restart without recreating data
restart: down up

## storage: Print authoritative storage map
storage:
	@bash scripts/ops/storage.sh

## logs: Follow logs [STACK=all|paperless|nextcloud SERVICE=...]
logs:
	@bash scripts/ops/logs.sh $(SERVICE)

## pull: Pull pinned images
pull:
	@bash scripts/ops/pull.sh

## update: Backup, pull, recreate, smoke
update: backup pull
	@bash scripts/ops/update.sh
	@$(MAKE) smoke

## backup: Backup stack(s) [STACK=all|nextcloud|paperless]
backup:
	@bash scripts/ops/backup.sh

## restore: Restore from backup BACKUP=... [STACK=... FORCE=1]
restore:
	@if [ -z "$(BACKUP)" ]; then echo "Error: BACKUP= required"; exit 1; fi
	@BACKUP="$(BACKUP)" FORCE="$(FORCE)" STACK="$(STACK)" bash scripts/ops/restore.sh

## clean: Destructive operation - requires FORCE=1
clean:
	@if [ "$(FORCE)" != "1" ]; then echo "Destructive. Use FORCE=1"; $(MAKE) storage; exit 1; fi
	@bash scripts/ops/clean.sh

## dev: Local development profile
dev:
	@$(MAKE) PROFILE=dev ENV=dev up

## deploy: Deploy to remote host HOST=<ssh-target>
deploy:
	@if [ -z "$(HOST)" ] || [ "$(HOST)" = "local" ]; then echo "Error: HOST= required"; exit 1; fi
	@bash scripts/ops/deploy.sh $(HOST)
