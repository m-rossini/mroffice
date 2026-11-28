#!/usr/bin/env bash
# mk-local-ca.sh — create a local CA + server cert for LAN-only https
# (no more "connection is not private" on the LAN entry points).
# Usage: bash scripts/nextcloud/mk-local-ca.sh [server-ip]   (default: 192.168.1.114)
# Output (gitignored): config/certs/{ca.crt,ca.key,aio.crt,aio.key}
# Trust: install ca.crt on every browsing machine (Windows: double-click →
# Local Machine → Trusted Root Certification Authorities; Firefox: its own
# store or set security.enterprise_roots.enabled=true).
set -e
IP="${1:-192.168.1.114}"
CERTS_DIR="$(cd "$(dirname "$0")/../../config/certs" 2>/dev/null && pwd)" || true
if [ -z "${CERTS_DIR:-}" ]; then
    mkdir -p "$(dirname "$0")/../../config/certs"
    CERTS_DIR="$(cd "$(dirname "$0")/../../config/certs" && pwd)"
fi
chmod 700 "$CERTS_DIR"

if [ -f "$CERTS_DIR/ca.crt" ] && [ -f "$CERTS_DIR/aio.crt" ]; then
    echo "✓ Local CA + server cert already exist in $CERTS_DIR (rm to regenerate)"
    exit 0
fi

echo "Generating local CA (825 days, the max browsers honour)..."
openssl req -x509 -newkey rsa:4096 -nodes \
    -keyout "$CERTS_DIR/ca.key" -out "$CERTS_DIR/ca.crt" \
    -days 825 -subj "/CN=mroffice Local CA" 2>/dev/null

echo "Generating server cert for IP $IP (+ localhost)..."
openssl req -newkey rsa:2048 -nodes \
    -keyout "$CERTS_DIR/aio.key" -out "$CERTS_DIR/aio.csr" \
    -subj "/CN=$IP" 2>/dev/null
cat > "$CERTS_DIR/aio.ext" <<EOF
subjectAltName = IP:$IP,DNS:localhost,DNS:mroffice.local,IP:127.0.0.1
EOF
openssl x509 -req -in "$CERTS_DIR/aio.csr" \
    -CA "$CERTS_DIR/ca.crt" -CAkey "$CERTS_DIR/ca.key" -CAcreateserial \
    -out "$CERTS_DIR/aio.crt" -days 825 \
    -extfile "$CERTS_DIR/aio.ext" 2>/dev/null
rm -f "$CERTS_DIR/aio.csr" "$CERTS_DIR/aio.ext" "$CERTS_DIR/ca.srl"

chmod 600 "$CERTS_DIR/ca.key" "$CERTS_DIR/aio.key"
chmod 644 "$CERTS_DIR/ca.crt" "$CERTS_DIR/aio.crt"
echo "✓ Certs ready in $CERTS_DIR"
echo "  Install ca.crt on each browsing machine (see header)."
