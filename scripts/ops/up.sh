#!/usr/bin/env bash
# Update up script for Nextcloud AIO

set -e
set -o pipefail
source "$(dirname "$0")/../lib/runtime.sh" 2>/dev/null || true

[ -f ".env" ] && set -a && source .env && set +a
restore_env
[ -f "config/.secrets.env" ] && set -a && source config/.secrets.env && set +a
restore_env

echo "=== mroffice up ==="
echo "RUNTIME: $RUNTIME | PROFILE: $PROFILE | STACK: ${STACK:-all}"

make config || exit 1

STACK=${STACK:-all}

# Load pinned versions (tags) so compose uses explicit versions, never :latest-by-accident
[ -f "config/versions.env" ] && set -a && source config/versions.env && set +a
restore_env

# NOTE: `compose` comes from scripts/lib/runtime.sh (project name via exported env).
paperless_compose() {
    compose -f compose/paperless.yml "$@"
}

if [ "$STACK" = "nextcloud" ] || [ "$STACK" = "all" ]; then
    echo ""
    echo "--- Nextcloud AIO ---"
    if [ -n "${PAPERLESS_URL:-}" ]; then
        echo "Paperless URL: ${PAPERLESS_URL} (local stack when STACK includes paperless)"
    fi
    if [ "$RUNTIME" = "podman" ]; then
        # Check for podman socket
        if [ -S "/run/podman/podman.sock" ]; then
            echo "✓ Podman socket found at /run/podman/podman.sock"
            export DOCKER_SOCKET_PATH=/run/podman/podman.sock
        elif [ -S "$XDG_RUNTIME_DIR/podman/podman.sock" ]; then
            echo "✓ Podman socket found at $XDG_RUNTIME_DIR/podman/podman.sock"
            export DOCKER_SOCKET_PATH=$XDG_RUNTIME_DIR/podman/podman.sock
        else
            echo "⚠ Podman socket not found. AIO may need rootful podman or docker compatibility."
            echo "  Try: systemctl --user enable --now podman.socket or sudo systemctl enable --now podman.socket"
        fi
    fi
    
    if [ -f "compose/nextcloud-aio.yml" ]; then
        # AIO hard-requires the literal volume name 'nextcloud_aio_mastercontainer'
        # (compose would prefix it). Create is idempotent — no-op if it exists.
        rt volume create nextcloud_aio_mastercontainer >/dev/null
        # TLS proxy config (Caddy). Written every up so a changed NEXTCLOUD_FQDN
        # takes effect; Caddy picks it up via `caddy reload` below.
        _tls_dir="${DATA_ROOT:-/srv/mroffice}/tls-proxy"
        mkdir -p "$_tls_dir/data" "$_tls_dir/config"
        export TLS_CERT_DIR="$(cd "$(dirname "$0")/../../config/certs" 2>/dev/null && pwd || echo "$(pwd)/config/certs")"
        _tls_sum_before="$(sha256sum "$_tls_dir/Caddyfile" 2>/dev/null | cut -d' ' -f1)"
        if [ -n "${NEXTCLOUD_FQDN:-}" ]; then
            # Public mode: automatic Let's Encrypt for the domain.
            cat > "$_tls_dir/Caddyfile" <<EOF
{
	admin off
}
${NEXTCLOUD_FQDN} {
	reverse_proxy https://127.0.0.1:${APACHE_PORT:-11000} {
		transport http {
			tls_insecure_skip_verify
		}
	}
}
EOF
        else
            # LAN mode: local CA + fixed cert, no warnings once ca.crt is
            # trusted on the browsing machine. Generate on first use.
            if [ ! -f "$TLS_CERT_DIR/aio.crt" ]; then
                bash "$(dirname "$0")/../nextcloud/mk-local-ca.sh" "${TLS_LAN_IP:-192.168.1.114}"
                export TLS_CERT_DIR="$(cd "$(dirname "$0")/../../config/certs" && pwd)"
            fi
            _lan_ip="${TLS_LAN_IP:-192.168.1.114}"
            _lan_port="${TLS_LAN_PORT:-8443}"
            # default_sni: browsers omit SNI for literal-IP URLs (RFC 6066);
            # without it Caddy aborts the handshake and the warning persists.
            cat > "$_tls_dir/Caddyfile" <<EOF
{
	admin off
	default_sni ${_lan_ip}
}
https://${_lan_ip}:${_lan_port} {
	tls /certs/aio.crt /certs/aio.key
	reverse_proxy https://127.0.0.1:${AIO_PORT:-8080} {
		transport http {
			tls_insecure_skip_verify
		}
	}
}
https://localhost:${_lan_port} {
	tls /certs/aio.crt /certs/aio.key
	reverse_proxy https://127.0.0.1:${AIO_PORT:-8080} {
		transport http {
			tls_insecure_skip_verify
		}
	}
}
EOF
            unset _lan_ip _lan_port
        fi
        unset _tls_dir
        echo "Starting Nextcloud AIO mastercontainer + TLS proxy..."
        compose -f compose/nextcloud-aio.yml up -d 2>&1 | tail -20
        # Caddy has no admin API (admin off): restart it only when its
        # config actually changed so a new FQDN takes effect.
        if [ "$(sha256sum "${DATA_ROOT:-/srv/mroffice}/tls-proxy/Caddyfile" | cut -d' ' -f1)" != "${_tls_sum_before:-}" ]; then
            rt restart mroffice-tls-proxy >/dev/null 2>&1 || true
        fi
        unset _tls_sum_before
        echo ""
        echo "AIO Mastercontainer starting. Access at:"
        echo "  https://localhost:${APACHE_PORT:-11000} (after setup, self-signed on LAN)"
        echo "  Admin interface: https://localhost:${AIO_PORT:-8080} (accept the self-signed cert)"
        if [ -n "${NEXTCLOUD_FQDN:-}" ]; then
            echo "  Public Nextcloud: https://${NEXTCLOUD_FQDN} (valid cert once DNS + ports 80/443 are live)"
        else
            echo "  LAN AIO (no cert warning once config/certs/ca.crt is trusted): https://${TLS_LAN_IP:-192.168.1.114}:${TLS_LAN_PORT:-8443}"
        fi
        echo ""
        echo "Complete AIO setup in browser, then configure Collabora through AIO interface."
    fi
fi

if [ "$STACK" = "paperless" ] || [ "$STACK" = "all" ]; then
    echo ""
    echo "--- Paperless-ngx (local unified stack) ---"
    if [ -f "compose/paperless.yml" ]; then
        # pgAdmin auto-registers the paperless db on first launch via this file
        # (no password stored in git: generated here under DATA_ROOT, 600).
        _pgadmin_servers_json="${DATA_ROOT:-/srv/mroffice}/paperless/pgadmin-servers.json"
        if [ ! -f "$_pgadmin_servers_json" ]; then
            cat > "$_pgadmin_servers_json" <<EOF
{"Servers": {"1": {"Name": "paperless", "Group": "Servers", "Host": "db", "Port": 5432, "MaintenanceDB": "postgres", "Username": "${POSTGRES_USER:-paperless}", "SSLMode": "prefer"}}}
EOF
            # World-readable on purpose: the pgadmin container runs as uid 5050
            # and only needs to READ this file (no password inside by design;
            # pgAdmin prompts for the DB password on first connect).
            chmod 644 "$_pgadmin_servers_json"
        fi
        unset _pgadmin_servers_json
        echo "Starting Paperless-ngx + gotenberg + tika + pgadmin (ollama only with COMPOSE_PROFILES=ai)..."
        paperless_compose up -d 2>&1 | tail -20
        echo ""
        echo "Paperless UI: http://localhost:${PAPERLESS_PORT:-8000}"
        echo "DB admin (pgAdmin): http://localhost:${PGADMIN_PORT:-5050} (login: ${PGADMIN_DEFAULT_EMAIL:-admin@example.com})"
        echo "Feed documents: make consume FILE=/path/to/doc.pdf (watches ${DATA_ROOT:-/srv/mroffice}/paperless/consume/)"
        if [ "${PAPERLESS_AI_ENABLED:-0}" = "1" ]; then
            echo "AI enabled: ${PAPERLESS_AI_LLM_MODEL:-qwen3:8b} via ${PAPERLESS_AI_LLM_ENDPOINT:-http://ollama:11434}"
            echo "  (run with COMPOSE_PROFILES=ai to start ollama)"
        fi
    fi
fi

echo ""
echo "=== Up complete ==="
echo "Run 'make ps' to check status"
