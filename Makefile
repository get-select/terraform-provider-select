# SPDX-License-Identifier: MPL-2.0

.PHONY: codegen build install clean reset test test-go test-all test-usage-group test-snowflake test-databricks test-bigquery test-aws test-azure test-connections test-budget test-team test-role test-sso-group test-monitor test-sweep test-validate test-clean setup-dev-overrides docs remote-ci-test-suite
# The provider is generated from the v2 API's OpenAPI document. specpatch fills
# in what tfplugingen-openapi cannot produce — dropped descriptions, sensitive
# attributes, plan modifiers. See tools/specpatch.
codegen-go:
	mkdir -p ./internal/provider
	tfplugingen-openapi generate \
		--config generator_config.v2.yml \
		--output ./internal/provider/provider_code_spec.v2.json \
		openapi.v2.json
	go run ./tools/specpatch \
		-spec openapi.v2.json \
		-code-spec ./internal/provider/provider_code_spec.v2.json \
		-overrides generator_overrides.v2.yml
	tfplugingen-framework generate all \
		--input ./internal/provider/provider_code_spec.v2.json \
		--output ./internal/provider

codegen:
	@echo "Fetching OpenAPI spec..."
	curl -s -o openapi.v2.json https://api.select.dev/v2/openapi.json
	@echo "OpenAPI spec downloaded successfully"
	make codegen-go
build:
	@echo "Building provider..."
	go mod tidy
	go build ./...
	@echo "Build complete!"
install: build
	@echo "Installing provider..."
	go install .
	@echo "Install complete!"
clean:
	@echo "Cleaning Terraform state files..."
	rm -f terraform.tfstate terraform.tfstate.backup
	@echo "Cleaning Go build cache..."
	go clean -cache
	@echo "Cleaning Go installed packages..."
	go clean -i ./... || true
	@echo "Cleaning generated provider code..."
	rm -rf ./internal/provider/
	@echo "Cleaning downloaded OpenAPI spec..."
	rm -f openapi.v2.json
	@echo "Tidying Go modules..."
	go mod tidy
	@echo "Clean complete!"
reset: clean codegen install
	@echo "Complete reset finished! Provider rebuilt with latest changes."

# Setup dev overrides for local development
setup-dev-overrides:
	@echo "Setting up Terraform dev overrides..."
	@mkdir -p ~/.terraform.d
	cp example.terraformrc ~/.terraform.d/.terraformrc
	@if [ "$$(uname)" = "Darwin" ]; then \
		sed -i '' "s|{{GO_PATH_BIN}}|$$HOME/go/bin|g" ~/.terraform.d/.terraformrc; \
	else \
		sed -i "s|{{GO_PATH_BIN}}|$$HOME/go/bin|g" ~/.terraform.d/.terraformrc; \
	fi
	@echo "Dev overrides configured in ~/.terraform.d/.terraformrc"
	cat ~/.terraform.d/.terraformrc
	cp ~/.terraform.d/.terraformrc ./.terraformrc
	cp ~/.terraform.d/.terraformrc ~/.terraformrc


# Testing targets
test-validate:
	@echo "Validating test configurations..."
	# Critical: Dev overrides require TF_CLI_CONFIG_FILE to be set in CI environments
	# The terraform validate command will show a warning about dev overrides when working correctly
	@cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform validate
	# The user admin guide embeds this full root module. It needs no credentials
	# to validate.
	@cd examples/guides/user_admin && TF_CLI_CONFIG_FILE=../../../.terraformrc terraform validate
	terraform fmt -check -recursive examples/guides
	terraform fmt -check -recursive examples/data-sources
	@echo "Test configuration validation complete!"


# Unit tests for the hand-written glue: request payloads, type conversion, and
# the codegen post-processor. These need no API and no credentials.
test-go:
	@echo "Running Go tests..."
	go test ./internal/... ./tools/...

test-all:
	@echo "Running all Terraform provider tests..."
	@echo "========================================="
	@echo "Running provider tests..."
	@echo "Note: Skipping terraform init when using dev overrides (as recommended by Terraform)"
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=provider.tftest.hcl
	@echo "========================================="
	@echo "All tests completed!"

# Snowflake account tests, which manage a real connection: creating one makes
# SELECT validate the configuration against Snowflake, so these need credentials
# that work and are kept out of `make test`.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with snowflake_accounts:read and :write
#   TF_VAR_select_organization_id
#   TF_VAR_snowflake_account_id, TF_VAR_snowflake_username,
#   TF_VAR_snowflake_private_key, TF_VAR_snowflake_role,
#   TF_VAR_snowflake_warehouse, TF_VAR_snowflake_export_storage_integration_name
test-snowflake:
	@echo "Running Snowflake account tests against a real Snowflake connection..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=snowflake_account.tftest.hcl

# Databricks connection tests, which manage a real connection: creating one makes
# SELECT validate the configuration against Databricks, so these need a service
# principal that works and are kept out of `make test`.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with databricks_connections:read and :write
#   TF_VAR_select_organization_id
#   TF_VAR_databricks_account_id, TF_VAR_databricks_workspace_url,
#   TF_VAR_databricks_warehouse_id, TF_VAR_databricks_client_id,
#   TF_VAR_databricks_client_secret
test-databricks:
	@echo "Running Databricks connection tests against a real Databricks account..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=databricks_connection.tftest.hcl

# BigQuery connection tests, which manage a real connection: creating one makes
# SELECT validate the configuration against BigQuery, so these need a GCP
# project and service account that work and are kept out of `make test`.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with bigquery_connections:read and :write
#   TF_VAR_select_organization_id
#   TF_VAR_bigquery_gcp_project_id, TF_VAR_bigquery_dataset_id,
#   TF_VAR_bigquery_billing_account_id, TF_VAR_bigquery_service_account
test-bigquery:
	@echo "Running BigQuery connection tests against a real GCP project..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=bigquery_connection.tftest.hcl

# AWS connection tests, which manage a real connection: creating one makes
# SELECT read the Cost and Usage Report out of S3, so these need an AWS
# account with a real CUR delivery and are kept out of `make test`.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with aws_accounts:read and :write
#   TF_VAR_select_organization_id
#   TF_VAR_aws_account_id, TF_VAR_aws_s3_bucket, TF_VAR_aws_s3_prefix,
#   TF_VAR_aws_region, TF_VAR_aws_role_arn
test-aws:
	@echo "Running AWS connection tests against a real AWS account..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=aws_connection.tftest.hcl

# Azure connection tests, which manage a real connection: creating one makes
# SELECT sign in to the tenant by federation and read a FOCUS cost export, so
# these need an app registration that trusts SELECT and a real export, and are
# kept out of `make test`.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with connections:read and :write
#   TF_VAR_select_organization_id
#   TF_VAR_azure_tenant_id, TF_VAR_azure_client_id, TF_VAR_azure_storage_account,
#   TF_VAR_azure_container, TF_VAR_azure_path_prefix
test-azure:
	@echo "Running Azure connection tests against a real Azure cost export..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=azure_connection.tftest.hcl

# The five connection suites in one target. Each manages a real connection, so
# this needs every credential the individual targets do.
test-connections: test-snowflake test-databricks test-bigquery test-aws test-azure

# Budget tests. Unlike the five connection suites, creating a budget makes no
# call to an external system — SELECT stores the definition directly — so this
# needs nothing beyond the same API key and organization every other test
# already uses.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with budgets:read and :write
#   TF_VAR_select_organization_id
test-budget:
	@echo "Running budget tests..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=budget.tftest.hcl

# Team tests: select_team, select_team_member and the select_team data source.
# Like budgets, a team makes no call to an external system, so this needs only
# the API key and organization every other test already uses.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with teams:read and :write
#   TF_VAR_select_organization_id
# Optional:
#   TF_VAR_team_member_email   the user the test adds to its team
test-team:
	@echo "Running team tests..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=team.tftest.hcl

# Role grant tests: select_team_role, select_user_role and select_default_role,
# and a read of the select_users data source.
# Like teams, a role grant makes no call to an external system, so this needs
# only the API key and organization every other test already uses. The suite
# makes its own team, usage group set and usage group to grant roles on.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with teams, users, default_roles and
#                              usage_group_sets read and write scopes
#   TF_VAR_select_organization_id
# Optional:
#   TF_VAR_role_name_prefix    start of the names the suite gives its team, set and group
#   TF_VAR_role_user_email     the email the suite grants a user role to; not a real user.
#                              The sweep does not reach the local default; pass it in
#                              CI_SWEEP_USER_EMAILS to `make test-sweep` to clean it up.
test-role:
	@echo "Running role grant tests..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=role.tftest.hcl

# SSO group tests: select_sso_group with its inline roles, and a team member
# of type sso_group that refers to the group. Like role grants, an SSO group
# makes no call to an external system. The suite makes its own team, usage
# group set and usage group.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with sso_groups, teams and
#                              usage_group_sets read and write scopes
#   TF_VAR_select_organization_id
# Optional:
#   TF_VAR_sso_group_name_prefix  start of the names the suite gives its group, team, set and usage group
test-sso-group:
	@echo "Running SSO group tests..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=sso_group.tftest.hcl

# Monitor tests: select_alert_integration (resource and data source), the
# email and MS Teams alert destinations, and a budget_threshold monitor. No
# resource here calls an external system on create, so this needs only the API
# key and organization every other test already uses. The organization must
# have email alerts enabled; the suite reads that integration. Destroy disables
# the MS Teams webhook integration for the full organization, so run it only
# against a test organization.
#
# Required environment:
#   TF_VAR_select_api_key      an API key with monitors, alert_destinations,
#                              alert_integrations and budgets read and write scopes
#   TF_VAR_select_organization_id
# Optional:
#   TF_VAR_monitor_name        start of the names, email address and channel the suite uses
test-monitor:
	@echo "Running monitor tests..."
	cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform test -filter=monitor.tftest.hcl

# Alias for the e2e workflow, whose matrix runs `make test-${{ matrix.platform }}`
# for every leg. The usage group suite already runs as part of test-all
# (provider.tftest.hcl), so this just gives it a matching name rather than
# splitting it into its own filtered target.
test-usage-group: test-all

# Remove connections, monitors, alert destinations, budgets, usage group sets,
# teams, SSO groups and role grants a failed run left attached to the
# organization.
# `terraform test` tears down what it can, but a run killed mid-apply — or one
# whose destroy the API refused — leaves a resource behind. A leaked connection
# then fails the next run outright, on the name already being in use; a leaked
# budget only accumulates, since SELECT allows budgets to share a name. Safe to
# run at any time: it only touches resources whose name carries
# CI_RESOURCE_PREFIX. A role grant has no name: the script deletes only the
# default grants on a usage group in a prefixed set, and the direct grants of
# the test emails in CI_SWEEP_USER_EMAILS.
#
# Required environment:
#   SELECT_API_KEY, SELECT_ORGANIZATION_ID, and optionally SELECT_API_URL
#   CI_RESOURCE_PREFIX         defaults to terraform-test
# Optional:
#   CI_SWEEP_USER_EMAILS       test emails whose direct role grants are deleted;
#                              only an email that starts with CI_RESOURCE_PREFIX
#                              is swept. CI sets the role suite's per-run email.
test-sweep:
	@echo "Sweeping leftover test connections, monitors, alert destinations, budgets, usage group sets, teams, SSO groups and role grants..."
	./scripts/ci-cleanup-connections.sh

test-clean:
	@echo "Cleaning up test resources..."
	@echo "Removing test state files..."
	find tests/ -name "terraform.tfstate*" -delete
	find tests/ -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true
	find tests/ -name ".terraform.lock.hcl" -delete
	@echo "Test cleanup complete!"

# Convenience alias. Excludes test-snowflake, test-databricks, test-bigquery,
# test-aws and test-azure, which need real credentials for the system being
# connected.
test: test-go test-all

docs:
	@echo "Generating provider schema and documentation..."
	@echo "Note: This requires the provider to be built and dev overrides to be configured"
	@echo "Using templates from templates/ directory to preserve custom documentation"
	@cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform providers schema -json | sed 's/"registry.terraform.io\/get-select\/select"/"select"/g' > ../providers-schema.json
	tfplugindocs generate --provider-name=select --providers-schema=providers-schema.json --website-source-dir=templates
	rm providers-schema.json

	@echo "Consider using https://registry.terraform.io/tools/doc-preview to preview the documentation"


remote-ci-test-suite:
	@echo "Starting complete CI test suite..."
	@echo "Note: This command requires TF_VAR_select_api_key and TF_VAR_select_organization_id environment variables to be set"
	@echo "Cleaning up any existing binaries..."
	make clean
	@echo "Generating code from OpenAPI spec..."
	make codegen
	@echo "Setting up dev overrides..."
	make setup-dev-overrides
	@echo "Building and installing provider..."
	make install
	@echo "Running tests with dev overrides..."
	@cd tests && TF_CLI_CONFIG_FILE=../.terraformrc terraform validate
	@echo "Remote CI test suite completed successfully!"

# Help target
help:
	@echo "Available targets:"
	@echo "  codegen          - Generate provider code from OpenAPI spec"
	@echo "  build            - Build the provider"
	@echo "  install          - Install the provider locally"
	@echo "  setup-dev-overrides - Setup Terraform dev overrides for local development"
	@echo "  docs             - Generate provider documentation (requires build + dev overrides)"
	@echo "  clean            - Clean build artifacts and state files"
	@echo "  reset            - Complete reset: clean, codegen, and install"
	@echo ""
	@echo "Testing targets:"
	@echo "  test-validate    - Validate test configuration syntax"
	@echo "  test-go          - Run Go unit tests (no API access needed)"
	@echo "  test-all         - Run the Terraform provider tests"
	@echo "  test-usage-group - Alias for test-all, named for the e2e workflow's matrix"
	@echo "  test             - Run test-go and test-all"
	@echo "  test-snowflake   - Run Snowflake account tests (needs real Snowflake credentials)"
	@echo "  test-databricks  - Run Databricks connection tests (needs real Databricks credentials)"
	@echo "  test-bigquery    - Run BigQuery connection tests (needs a real GCP project and service account)"
	@echo "  test-aws         - Run AWS connection tests (needs a real AWS account and CUR bucket)"
	@echo "  test-azure       - Run Azure connection tests (needs a real Azure cost export and app registration)"
	@echo "  test-connections - Run all five connection test suites"
	@echo "  test-budget      - Run budget tests (needs only an API key; no external system involved)"
	@echo "  test-team        - Run team tests (needs only an API key; no external system involved)"
	@echo "  test-role        - Run role grant tests (needs only an API key; no external system involved)"
	@echo "  test-sso-group   - Run SSO group tests (needs only an API key; no external system involved)"
	@echo "  test-monitor     - Run monitor, alert destination and alert integration tests (needs only an API key)"
	@echo "  test-sweep       - Delete connections, budgets, usage group sets, teams, SSO groups and role grants a failed run left behind"
	@echo "  test-clean       - Clean up test resources and state files"
	@echo ""
	@echo "Run individual tests with:"
	@echo "  terraform test tests/provider.tftest.hcl"
	@echo "Or run specific test cases with:"
	@echo "  terraform test tests/provider.tftest.hcl -filter=create_usage_group_set"
	@echo ""
	@echo "  help             - Show this help message"

