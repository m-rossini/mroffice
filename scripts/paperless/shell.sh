#!/usr/bin/env bash
# shell: open a shell inside the Paperless webserver container.
# Usage: make shell

set -e
source "$(dirname "$0")/../lib/runtime.sh" 2>/dev/null || true

[ -f ".env" ] && set -a && source .env && set +a
restore_env

compose -f compose/paperless.yml exec webserver bash
