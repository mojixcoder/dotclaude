# Pin to the latest stable tag of github.com/vektra/mockery/v3.
MOCKERY_VERSION := vX.Y.Z

# Enables the generated mocks. Never use it for production builds.
DEV_TAGS := -tags=dev

# Options for `make test`.
PKG ?= ./...
COVER ?=
ARGS ?=

.DEFAULT_GOAL := help

.PHONY: help
help: ## Show available targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "%-8s %s\n", $$1, $$2}'

.PHONY: lint
lint: ## Run the linter
	golangci-lint run ./...

.PHONY: test
test: ## Run tests; options: COVER=1 PKG=./internal/user ARGS="-run TestFind -v"
	go test $(DEV_TAGS) -race $(if $(COVER),-coverprofile=coverage.out) $(ARGS) $(PKG)
ifneq ($(COVER),)
	@grep -v '/internal/mocks/' coverage.out > coverage.tmp && mv coverage.tmp coverage.out
	go tool cover -func=coverage.out
endif

.PHONY: mocks
mocks: ## Generate mocks
	go run github.com/vektra/mockery/v3@$(MOCKERY_VERSION)

.PHONY: up
up: ## Start docker compose services
	docker compose up -d --wait

.PHONY: down
down: ## Stop docker compose services
	docker compose down
