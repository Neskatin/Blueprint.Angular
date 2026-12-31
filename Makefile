# =============================================================================
# Makefile for Blueprint.Angular
#
# Shortcuts for the common development commands. Run `make` or `make help`
# to list all targets.
# =============================================================================

# Limit start, build, and test to one project: `make test PROJECT=blueprint-app`
PROJECT ?=

.DEFAULT_GOAL := help

.PHONY: help
help: ## Show this help
	@awk 'BEGIN {FS = ":.*##"; printf "Usage: make \033[36m<target>\033[0m\n\nTargets:\n"} \
		/^[a-zA-Z0-9_-]+:.*##/ { printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

.PHONY: restore
restore: ## Install the locked dependencies
	pnpm install --frozen-lockfile

.PHONY: start
start: ## Start the dev server
	pnpm start $(PROJECT)

.PHONY: build
build: ## Build all projects, libraries first
	pnpm run build $(PROJECT)

.PHONY: test
test: ## Run all tests with code coverage (reports in coverage/ and test-results/)
	pnpm run test $(PROJECT)

.PHONY: format
format: ## Apply code formatting
	pnpm run format

.PHONY: lint
lint: ## Check formatting, code, templates, and accessibility
	pnpm run lint

.PHONY: lint-fix
lint-fix: ## Fix lint and formatting problems
	pnpm run lint:fix

.PHONY: license
license: ## Check the licenses of all production packages
	pnpm run license

.PHONY: i18n
i18n: ## Check that translations are complete
	pnpm run i18n

.PHONY: i18n-extract
i18n-extract: ## Update the source catalog messages.xlf from the code
	pnpm run i18n:extract

.PHONY: audit
audit: ## Check production packages for known vulnerabilities
	pnpm run audit:prod

.PHONY: outdated
outdated: ## List outdated packages
	pnpm outdated

.PHONY: version
version: ## Show the GitVersion-calculated version
	dotnet tool restore
	dotnet tool run dotnet-gitversion -- --show-variable SemVer

.PHONY: clean
clean: ## Remove build output, caches, and test results
	rm -rf dist coverage test-results out-tsc .angular

.PHONY: check
check: restore lint license i18n build test ## Run all pre-PR checks
