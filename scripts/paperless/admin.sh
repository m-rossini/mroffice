#!/usr/bin/env bash
# admin: create the Paperless superuser (interactive).
# Usage: make admin

set -e
source "$(dirname "$0")/../lib/runtime.sh" 2>/dev/null || true

[ -f ".env" ] && set -a && source .env && set +a
restore_env

compose -f compose/paperless.yml exec webserver python3 manage.py createsuperuser
