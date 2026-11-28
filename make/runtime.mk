# Runtime subject: container engine detection + inspection.
# RUNTIME empty = auto-detect a working daemon (podman first, then docker).
# Explicit RUNTIME/COMPOSE (make arg, env, .env) always wins via ?=.

RUNTIME ?= $(shell command -v podman >/dev/null 2>&1 && podman info >/dev/null 2>&1 && echo podman || (command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1 && echo docker))
COMPOSE ?= $(if $(RUNTIME),$(RUNTIME) compose)

## doctor: Detect runtime, versions, ports, DNS/TLS readiness
doctor:
	@bash scripts/runtime/doctor.sh

## ps: Show container status
ps:
	@$(RUNTIME) ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || docker ps -a 2>/dev/null

## status: Show container status
status: ps
