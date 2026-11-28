#!/usr/bin/env bash
# consume: queue a file for Paperless import.
# Usage: make consume FILE=/path/to/doc.pdf  (or FILE=... bash scripts/paperless/consume.sh)

set -e
source "$(dirname "$0")/../lib/runtime.sh" 2>/dev/null || true

[ -f ".env" ] && set -a && source .env && set +a
restore_env

FILE="${1:-${FILE:-}}"
[ -z "$FILE" ] && { echo "Usage: make consume FILE=/path/to/document.pdf"; exit 1; }
[ -f "$FILE" ] || { echo "No such file: $FILE"; exit 1; }
[ -d "${DATA_ROOT:-/srv/mroffice}/paperless/consume" ] || { echo "Consume dir missing: ${DATA_ROOT:-/srv/mroffice}/paperless/consume (run make init)"; exit 1; }

cp "$FILE" "${DATA_ROOT:-/srv/mroffice}/paperless/consume/"
echo "Queued $(basename "$FILE") for import."
