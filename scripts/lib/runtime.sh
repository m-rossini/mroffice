#!/usr/bin/env bash
# Runtime abstraction for podman/docker

# Empty means "not chosen": ensure_runtime() auto-detects a working engine
# (podman daemon first, then docker daemon). An explicit non-empty RUNTIME
# (make arg, environment, .env) is always respected and only validated.
RUNTIME=${RUNTIME:-}
COMPOSE=${COMPOSE:-}

detect_runtime() {
    if command -v podman >/dev/null 2>&1 && podman info >/dev/null 2>&1; then
        RUNTIME="podman"
        COMPOSE="podman compose"
        return 0
    elif command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
        RUNTIME="docker"
        COMPOSE="docker compose"
        return 0
    else
        echo "ERROR: Neither podman nor docker available/running"
        return 1
    fi
}

# Resolve RUNTIME/COMPOSE to something usable, or die with a clear message.
# Explicit RUNTIME wins (never silently switch engines: containers live
# per-engine, so switching would orphan or duplicate the stack).
ensure_runtime() {
    if [ -z "${RUNTIME:-}" ]; then
        if [ -n "${COMPOSE:-}" ]; then
            # Only COMPOSE given: engine is its first word.
            RUNTIME="${COMPOSE%% *}"
        else
            detect_runtime || {
                echo "ERROR: no working container engine (set RUNTIME=podman|docker explicitly, or start a daemon)" >&2
                return 1
            }
        fi
    fi
    if ! command -v "$RUNTIME" >/dev/null 2>&1; then
        echo "ERROR: RUNTIME=$RUNTIME explicitly configured but '$RUNTIME' binary not found" >&2
        return 1
    fi
    if [ -z "${COMPOSE:-}" ]; then
        COMPOSE="$RUNTIME compose"
    fi
    export RUNTIME COMPOSE
}

# Best effort at source time so $RUNTIME is meaningful to callers
# (branching, echo). Never fatal here: scripts are sourced with `|| true`
# and the real gate is ensure_runtime() inside rt()/compose().
if [ -z "${RUNTIME:-}" ] && [ -z "${COMPOSE:-}" ]; then
    detect_runtime >/dev/null 2>&1 || true
elif [ -z "${COMPOSE:-}" ] && [ -n "${RUNTIME:-}" ]; then
    COMPOSE="$RUNTIME compose"
elif [ -z "${RUNTIME:-}" ] && [ -n "${COMPOSE:-}" ]; then
    RUNTIME="${COMPOSE%% *}"
fi
export RUNTIME COMPOSE

rt() {
    ensure_runtime || return 1
    case "$1" in
        ps)
            $RUNTIME ps "$@"
            ;;
        run)
            $RUNTIME run "$@"
            ;;
        exec)
            $RUNTIME exec "$@"
            ;;
        *)
            $RUNTIME "$@"
            ;;
    esac
}

compose_cmd() {
    ensure_runtime || return 1
    $COMPOSE "$@"
}

# Orchestration vars that `make VAR=x target` (and the environment) must win over
# .env files for. Snapshot them now (runtime.sh is sourced before any .env file),
# call `restore_env` after sourcing env files.
_mroffice_orch_vars="RUNTIME COMPOSE COMPOSE_PROJECT_NAME PROFILE ENV HOST STACK DATA_ROOT BACKUP_TARGET FORCE SERVICE FILE BACKUP"
for _v in $_mroffice_orch_vars; do
    if [ -n "${!_v+x}" ]; then
        printf -v "_mroffice_saved_${_v}" '%s' "${!_v}"
    else
        printf -v "_mroffice_saved_${_v}" '%s' '__MROFFICE_UNSET__'
    fi
done
unset _v

# Restore CLI/environment orchestration vars after sourcing .env/secret/version files.
restore_env() {
    local _v _s
    for _v in $_mroffice_orch_vars; do
        _s="_mroffice_saved_${_v}"
        if [ "${!_s}" != '__MROFFICE_UNSET__' ]; then
            printf -v "$_v" '%s' "${!_s}"
        fi
    done
}

# Project name for every compose invocation. Exported (not a --project-name flag):
# compose's own .env parsing chokes on our space-containing `COMPOSE="... compose"`
# line, so an explicit env var is the reliable channel on all engine versions.
COMPOSE_PROJECT_NAME=${COMPOSE_PROJECT_NAME:-mroffice}
compose() {
    ensure_runtime || return 1
    # $COMPOSE is "podman compose" or "docker compose" (contains a space) — no quoting.
    # shellcheck disable=SC2086
    COMPOSE_PROJECT_NAME="$COMPOSE_PROJECT_NAME" COMPOSE_PROFILES="${COMPOSE_PROFILES:-}" $COMPOSE "$@"
}

export -f detect_runtime ensure_runtime rt compose_cmd compose restore_env
export RUNTIME COMPOSE COMPOSE_PROJECT_NAME
