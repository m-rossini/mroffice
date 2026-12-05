# Nextcloud/AIO subject: every variable consumed by compose/nextcloud-aio.yml.
# Lifecycle verbs (up/down/...) live in make/ops.mk and take STACK=nextcloud —
# there are no Nextcloud-only targets, so this fragment owns the configuration
# surface. Effective values equal the compose :- fallbacks; explicit settings
# (make arg, env, .env) always win via ?=.

# Host ports come from the workspace port registry so sibling projects never
# clash; fall back to the historical values when the registry is absent.
AIO_PORT ?= $(or $(MROFFICE_PORT_NEXTCLOUD),8080)
# AIO apache host port (moved off 443: the Caddy TLS proxy owns 80/443).
APACHE_PORT ?= $(or $(MROFFICE_PORT_NEXTCLOUD_APACHE),11000)
APACHE_IP_BINDING ?= 0.0.0.0
NEXTCLOUD_ADMIN_USER ?= admin
NEXTCLOUD_DATADIR ?= ${DATA_ROOT}/nextcloud/data
NEXTCLOUD_DOMAIN ?= nextcloud.local
COLLABORA_DOMAIN ?= collabora.local
SKIP_DOMAIN_VALIDATION ?= false
TLS_MODE ?= selfsigned
# Public hostname (needs DNS A record + ports 80/443 forwarded). When set,
# the Caddy TLS proxy serves it with automatic Let's Encrypt certs.
NEXTCLOUD_FQDN ?=
# LAN https (no warnings once config/certs/ca.crt is trusted). Used when
# NEXTCLOUD_FQDN is unset.
TLS_LAN_IP ?= 192.168.1.114
TLS_LAN_PORT ?= 8443
NEXTCLOUD_AIO_MASTERCONTAINER_IMAGE ?= nextcloud/all-in-one:latest
AIO_COMMUNITY_CONTAINERS ?=
DOCKER_SOCKET_PATH ?= /run/docker.sock
