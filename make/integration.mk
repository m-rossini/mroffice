# Integration subject: end-to-end checks, testing, linting.

INTEGRATION_MODE ?= consume-drop
PAPERLESS_API_URL ?= http://localhost:8000
NEXTCLOUD_PAPERLESS_SHARE ?= Paperless-Ingest

## smoke: End-to-end checks
smoke:
	@bash scripts/integration/smoke.sh

## integration-check: Verify integration
integration-check:
	@bash scripts/integration/integration_check.sh

## test: Config validation + tests
test:
	@bash tests/run.sh

## lint: shellcheck, yamllint, make -n, secret scan
lint:
	@bash scripts/integration/lint.sh
