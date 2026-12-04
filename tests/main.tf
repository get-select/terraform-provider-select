# SPDX-License-Identifier: MPL-2.0

# Main configuration file for Terraform provider testing

terraform {
  required_providers {
    select = {
      source = "get-select/select"
    }
  }
}

# Input variables that will be set by tests or environment
variable "select_api_key" {
  description = "API key for the Select provider"
  type        = string
  sensitive   = true
}

variable "select_organization_id" {
  description = "Organization ID for the Select provider"
  type        = string
}

# Which SELECT API the tests apply against. A local run defaults to a backend on
# localhost; CI points this at the deployed API. Switching between them is an
# environment variable rather than an edit here.
variable "select_api_url" {
  description = "Base URL of the SELECT API the tests run against"
  type        = string
  default     = "http://localhost:8000"
}

# Whether to manage the usage group set/group resources below. Default true so
# provider.tftest.hcl and `make test`/`test-all` are unaffected; each connection
# suite sets this false in its own file, since it shares this root module but
# has nothing to do with usage groups.
variable "enable_usage_group_tests" {
  description = "Whether to manage the usage group set/group test resources"
  type        = bool
  default     = true
}

# Test-specific variables with defaults. Overridable with TF_VAR_usage_group_set_name;
# a file-level default in provider.tftest.hcl would outrank that environment
# variable, which is why the tftest file no longer sets one.
variable "usage_group_set_name" {
  description = "Name for the usage group set. Overridable with TF_VAR_usage_group_set_name."
  type        = string
  default     = "terraform-test-set"
}

# The rename run block needs a second name. A run block cannot build one —
# Terraform does not expose var.* inside a run's variables block — so the
# suffix is its own variable and the name is composed below.
variable "usage_group_set_name_suffix" {
  description = "Appended to the usage group set name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "usage_group_set_order" {
  description = "Order for the usage group set"
  type        = number
  default     = 1
}

variable "test_team_id" {
  description = "Test team UUID. Overridable with TF_VAR_test_team_id for a different organization."
  type        = string
  default     = "2f0899e2-2746-4300-887c-524e64b5a138"
}

variable "usage_group_name" {
  description = "Name for the usage group. Overridable with TF_VAR_usage_group_name."
  type        = string
  default     = "terraform-test-group"
}

# The rename run block needs a second name. A run block cannot build one —
# Terraform does not expose var.* inside a run's variables block — so the
# suffix is its own variable and the name is composed below.
variable "usage_group_name_suffix" {
  description = "Appended to the usage group name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "usage_group_order" {
  description = "Order for the usage group"
  type        = number
  default     = 1
}

variable "usage_group_budget" {
  description = "Budget for the usage group"
  type        = number
  default     = null
}

# Filter expression variables (as strings to avoid function call issues)
variable "simple_filter_expression_json" {
  description = "Simple filter expression in JSON format"
  type        = string
  default     = "{\"filters\":[{\"field\":\"warehouse_name\",\"operator\":\"in\",\"values\":[\"SELECT_BACKEND\"]}],\"operator\":\"or\"}"
}

variable "complex_filter_expression_json" {
  description = "Complex filter expression in JSON format"
  type        = string
  default     = "{\"filters\":[{\"field\":\"warehouse_name\",\"operator\":\"in\",\"values\":[\"SELECT_BACKEND\"]},{\"field\":\"role_name\",\"operator\":\"in\",\"values\":[\"SELECT_BACKEND\",\"SELECT_CI\"]}],\"operator\":\"or\"}"
}

# Snowflake account test variables.
#
# Creating a Snowflake account makes SELECT validate the configuration against
# Snowflake for real, so these tests need credentials that work and are off by
# default. Set enable_snowflake_account_tests and the rest, then run
# `make test-snowflake`.
variable "enable_snowflake_account_tests" {
  description = "Whether to manage a real Snowflake account. Creating one requires working Snowflake credentials."
  type        = bool
  default     = false
}

variable "snowflake_account_id" {
  description = "Snowflake account identifier in ORGANIZATION-ACCOUNT form"
  type        = string
  default     = "terraform-test-org-terraform-test-account"
}

variable "snowflake_account_name" {
  description = "Display name for the Snowflake account in SELECT"
  type        = string
  default     = "terraform-test-account"
}

# The rename tests need a second name. A run block cannot build one — Terraform
# does not expose var.* inside a run's variables block — so the suffix is its own
# variable and the name is composed below.
variable "snowflake_account_name_suffix" {
  description = "Appended to the Snowflake account name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "snowflake_username" {
  description = "Snowflake user SELECT connects as"
  type        = string
  default     = "SELECT_USER"
}

variable "snowflake_private_key" {
  description = "PEM-encoded private key for the Snowflake user"
  type        = string
  sensitive   = true
  default     = ""
}

variable "snowflake_role" {
  description = "Snowflake role SELECT assumes"
  type        = string
  default     = "SELECT_ROLE"
}

variable "snowflake_warehouse" {
  description = "Snowflake warehouse SELECT runs its queries on"
  type        = string
  default     = "SELECT_WH"
}

variable "snowflake_sync_enabled" {
  description = "Whether SELECT syncs data for the test account"
  type        = bool
  default     = true
}

variable "snowflake_export_storage_integration_name" {
  description = "Snowflake storage integration used to export data to SELECT"
  type        = string
  default     = "SELECT_STORAGE_INTEGRATION"
}

# Databricks connection test variables.
#
# Creating a Databricks connection makes SELECT validate the configuration
# against Databricks for real, so these tests need a service principal that works
# and are off by default. Set enable_databricks_connection_tests and the rest,
# then run `make test-databricks`.
variable "enable_databricks_connection_tests" {
  description = "Whether to manage a real Databricks connection. Creating one requires working Databricks credentials."
  type        = bool
  default     = false
}

variable "databricks_connection_name" {
  description = "Display name for the Databricks connection in SELECT"
  type        = string
  default     = "terraform-test-databricks-connection"
}

# The rename tests need a second name. A run block cannot build one — Terraform
# does not expose var.* inside a run's variables block — so the suffix is its own
# variable and the name is composed below.
variable "databricks_connection_name_suffix" {
  description = "Appended to the Databricks connection name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "databricks_account_id" {
  description = "Databricks account SELECT reads usage and spend for"
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "databricks_workspace_url" {
  description = "URL of the workspace SELECT connects through, including the scheme"
  type        = string
  default     = "https://terraform-test.cloud.databricks.com"
}

variable "databricks_warehouse_id" {
  description = "SQL warehouse in that workspace SELECT runs its queries on"
  type        = string
  default     = "0000000000000000"
}

variable "databricks_client_id" {
  description = "Client ID of the service principal SELECT authenticates as"
  type        = string
  default     = ""
}

variable "databricks_client_secret" {
  description = "OAuth secret generated for that service principal"
  type        = string
  sensitive   = true
  default     = ""
}

variable "databricks_sync_enabled" {
  description = "Whether SELECT syncs data for the test connection"
  type        = bool
  default     = true
}

# BigQuery connection test variables.
#
# Creating a BigQuery connection makes SELECT validate the configuration
# against BigQuery for real, so these tests need a GCP project and service
# account that work and are off by default. Set enable_bigquery_connection_tests
# and the rest, then run `make test-bigquery`.
variable "enable_bigquery_connection_tests" {
  description = "Whether to manage a real BigQuery connection. Creating one requires a working GCP project and service account."
  type        = bool
  default     = false
}

variable "bigquery_connection_name" {
  description = "Display name for the BigQuery connection in SELECT"
  type        = string
  default     = "terraform-test-bigquery-connection"
}

# The rename tests need a second name. A run block cannot build one — Terraform
# does not expose var.* inside a run's variables block — so the suffix is its own
# variable and the name is composed below.
variable "bigquery_connection_name_suffix" {
  description = "Appended to the BigQuery connection name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "bigquery_gcp_project_id" {
  description = "GCP project SELECT reads BigQuery usage and spend from"
  type        = string
  default     = "terraform-test-project"
}

variable "bigquery_dataset_id" {
  description = "BigQuery dataset holding the project's billing and pricing exports"
  type        = string
  default     = "billing_export"
}

variable "bigquery_billing_account_id" {
  description = "Cloud Billing account the exports belong to, in XXXXXX-XXXXXX-XXXXXX form"
  type        = string
  default     = "000000-000000-000000"
}

variable "bigquery_service_account" {
  description = "GCP service account SELECT impersonates to reach the project"
  type        = string
  default     = "select@terraform-test-project.iam.gserviceaccount.com"
}

variable "bigquery_sync_enabled" {
  description = "Whether SELECT syncs data for the test connection"
  type        = bool
  default     = true
}

# AWS connection test variables.
#
# Creating an AWS connection makes SELECT read the Cost and Usage Report out of
# S3 for real, so these tests need an AWS account with a working CUR
# delivery and are off by default. Set enable_aws_connection_tests and the rest,
# then run `make test-aws`.
variable "enable_aws_connection_tests" {
  description = "Whether to manage a real AWS connection. Creating one requires an AWS account with a working CUR delivery."
  type        = bool
  default     = false
}

variable "aws_connection_name" {
  description = "Display name for the AWS connection in SELECT"
  type        = string
  default     = "terraform-test-aws-connection"
}

# The rename tests need a second name. A run block cannot build one — Terraform
# does not expose var.* inside a run's variables block — so the suffix is its own
# variable and the name is composed below.
variable "aws_connection_name_suffix" {
  description = "Appended to the AWS connection name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "aws_account_id" {
  description = "12-digit id of the AWS account that created the Cost and Usage Report export"
  type        = string
  default     = "000000000000"
}

variable "aws_s3_bucket" {
  description = "S3 bucket AWS delivers the account's Cost and Usage Report to"
  type        = string
  default     = "terraform-test-cur"
}

variable "aws_s3_prefix" {
  description = "Path within the bucket the report is delivered under. Null means the root of the bucket."
  type        = string
  default     = "reports"
}

variable "aws_region" {
  description = "AWS region the bucket is in"
  type        = string
  default     = "us-east-1"
}

variable "aws_role_arn" {
  description = "ARN of the role SELECT assumes. Its trust policy names SELECT's AWS account, with the test organization's external ID"
  type        = string
  default     = ""
}

variable "aws_sync_enabled" {
  description = "Whether SELECT syncs data for the test connection"
  type        = bool
  default     = true
}

# Azure connection test variables.
#
# Creating an Azure connection makes SELECT sign in to the tenant by federation
# and read a FOCUS cost export for real, so these tests need an app registration
# whose federated credential trusts SELECT, with read access to a container that
# holds an export. They are off by default. Set enable_azure_connection_tests
# and the rest, then run `make test-azure`.
variable "enable_azure_connection_tests" {
  description = "Whether to manage a real Azure connection. Creating one requires an app registration SELECT can sign in as and a FOCUS cost export it can read."
  type        = bool
  default     = false
}

variable "azure_connection_name" {
  description = "Display name for the Azure connection in SELECT"
  type        = string
  default     = "terraform-test-azure-connection"
}

# The rename test needs a second name, which a run block cannot build from
# var.*, so the suffix is its own variable, as it is for AWS.
variable "azure_connection_name_suffix" {
  description = "Appended to the Azure connection name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "azure_tenant_id" {
  description = "Directory (tenant) ID of the Microsoft Entra tenant the storage account belongs to"
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "azure_client_id" {
  description = "Application (client) ID of the app registration SELECT signs in as. Its federated credential uses the values select_azure_federation_setup returns"
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "azure_storage_account" {
  description = "Storage account the cost export writes to"
  type        = string
  default     = "terraformtestcost"
}

variable "azure_container" {
  description = "Container the cost export writes to"
  type        = string
  default     = "cost-exports"
}

variable "azure_path_prefix" {
  description = "Path within the container down to the export: its directory followed by its name"
  type        = string
  default     = "cost/select-focus-cost"
}

variable "azure_sync_enabled" {
  description = "Whether SELECT syncs data for the test connection"
  type        = bool
  default     = true
}

# Budget test variables.
#
# Unlike the five connection suites, creating a budget makes no call to an
# external system — SELECT stores the definition directly — so this suite
# needs nothing beyond the same API key and organization every other test
# already uses. It still defaults to off so provider.tftest.hcl and `make
# test`/`test-all` are unaffected by a resource that shares this root module
# but has nothing to do with usage groups.
variable "enable_budget_tests" {
  description = "Whether to manage a real budget"
  type        = bool
  default     = false
}

variable "budget_name" {
  description = "Display name for the budget in SELECT"
  type        = string
  default     = "terraform-test-budget"
}

# The rename tests need a second name. A run block cannot build one — Terraform
# does not expose var.* inside a run's variables block — so the suffix is its own
# variable and the name is composed below.
variable "budget_name_suffix" {
  description = "Appended to the budget name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

# Team test variables.
#
# Like budgets, a team makes no call to an external system, so this suite
# needs nothing beyond the API key and organization every other test already
# uses. It defaults to off so provider.tftest.hcl and `make test`/`test-all`
# are unaffected.
variable "enable_team_tests" {
  description = "Whether to manage a real team, team member and team data source"
  type        = bool
  default     = false
}

variable "team_name" {
  description = "Display name for the team in SELECT"
  type        = string
  default     = "terraform-test-team"
}

# The rename test needs a second name. A run block cannot build one — Terraform
# does not expose var.* inside a run's variables block — so the suffix is its
# own variable and the name is composed below.
variable "team_name_suffix" {
  description = "Appended to the team name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "team_default_member_role" {
  description = "default_member_role for the test team"
  type        = string
  default     = "editor"
}

# The user the member resource adds to the test team. It is only a member of
# the test team, which the suite deletes at the end.
variable "team_member_email" {
  description = "Email address of the user the test adds to the test team"
  type        = string
  default     = "terraform-test-member@example.com"
}

variable "team_member_role" {
  description = "Role of the test member within the test team"
  type        = string
  default     = "editor"
}

# Role grant test variables.
#
# Like teams, a role grant makes no call to an external system. The suite
# makes its own team, usage group set and usage group to grant roles on, so it
# needs nothing that only CI or a local operator can supply. It defaults to
# off so provider.tftest.hcl and `make test`/`test-all` are unaffected.
variable "enable_role_tests" {
  description = "Whether to manage a real team role, user role and default role grant"
  type        = bool
  default     = false
}

# The start of every name the suite gives a team, set or group. CI puts the
# run id in it, so the sweep can find what a failed run left behind.
variable "role_name_prefix" {
  description = "Prefix for the names of the team, usage group set and usage group the role suite makes"
  type        = string
  default     = "terraform-test-role"
}

# The user the suite grants a role to. The API accepts an email that has not
# signed in. The default is not a real address. CI gives every run its own
# email and has the sweep delete the direct grants it holds, so do not set this
# to a real user.
variable "role_user_email" {
  description = "Email address the role suite grants a user role to"
  type        = string
  default     = "terraform-test-role-user@example.com"
}

variable "user_role_role" {
  description = "Role of the test user role grant"
  type        = string
  default     = "viewer"
}

# When false, the team role grant moves from the usage group to the whole
# organization, which has to replace it.
variable "team_role_on_usage_group" {
  description = "Whether the test team role grant is scoped to the test usage group"
  type        = bool
  default     = true
}

# SSO group test variables.
#
# Like teams, an SSO group makes no call to an external system: SELECT stores
# the name and gives its roles to the members of the identity provider group.
# No identity provider group has the test name, so the
# roles reach nobody. The suite makes its own usage group set, usage group and
# team. It defaults to off so provider.tftest.hcl and `make test`/`test-all`
# are unaffected.
variable "enable_sso_group_tests" {
  description = "Whether to manage a real SSO group and a team member that refers to it"
  type        = bool
  default     = false
}

# The start of every name the suite gives an SSO group, team, set or group. CI
# puts the run id in it, so the sweep can find what a failed run left behind.
variable "sso_group_name_prefix" {
  description = "Prefix for the names of the SSO group, team, usage group set and usage group the SSO group suite makes"
  type        = string
  default     = "terraform-test-sso-group"
}

# The rename test needs a second name. A run block cannot build one, because
# Terraform does not expose var.* inside a run's variables block. So the
# suffix is its own variable and the name is composed below.
variable "sso_group_name_suffix" {
  description = "Appended to the SSO group name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

# When true, the group's organization-wide role changes from editor to
# monitor_editor: the update grants one role and revokes one. The usage group
# role does not change.
variable "sso_group_roles_updated" {
  description = "Whether the test SSO group holds its updated roles"
  type        = bool
  default     = false
}

# Monitor test variables.
#
# The monitor suite manages the email and MS Teams webhook alert integrations,
# an email and an MS Teams destination, a budget and a budget_threshold
# monitor. None of them calls an external system on create: SELECT does not
# check an email address or a webhook URL until it sends. The suite needs only
# the API key and organization every other test already uses. It defaults to
# off so provider.tftest.hcl and `make test`/`test-all` are unaffected.
#
# The alert integrations are organization-wide. Destroy disables them for the
# full test organization, so only this one suite may manage them.
variable "enable_monitor_tests" {
  description = "Whether to manage real alert integrations, destinations and a monitor"
  type        = bool
  default     = false
}

variable "monitor_name" {
  description = "Name of the test monitor. Also the start of its budget's name, its email address and its Teams channel, so the sweep finds them."
  type        = string
  default     = "terraform-test-monitor"
}

# A run block cannot build a second name, so the suffix is its own variable.
variable "monitor_name_suffix" {
  description = "Appended to the monitor name, so a run block can rename without restating it"
  type        = string
  default     = ""
}

variable "monitor_threshold" {
  description = "The percent of the budget at which the test monitor sends"
  type        = number
  default     = 80
}

variable "monitor_teams_channel_suffix" {
  description = "Appended to the Teams destination's channel, so a run block can update it in place"
  type        = string
  default     = ""
}

# Provider configuration
provider "select" {
  api_key         = var.select_api_key
  organization_id = var.select_organization_id
  select_api_url  = var.select_api_url
}

# count keeps these six out of the way of the connection suites: each one
# manages a real connection and shares this root module with provider.tftest.hcl,
# so an apply triggered by any run — in any file — creates every unconditional
# resource here regardless of which file asked for it. A connection suite's API
# key is scoped only to its own resource type, so an ungated usage group set
# 403s on "Insufficient scope"; even a fully-scoped key would then hit
# test_team's team_id, which defaults to a team in whatever org this was
# originally built against but not in a fresh one — override it with
# TF_VAR_test_team_id for a different organization. Neither is a real
# dependency these suites have, so enable_usage_group_tests just turns them off
# instead of working around it.

# Usage group set with SELECT organization scope
resource "select_usage_group_set" "test_org" {
  count = var.enable_usage_group_tests ? 1 : 0

  name  = "${var.usage_group_set_name}${var.usage_group_set_name_suffix}"
  order = var.usage_group_set_order
}

# Usage group set with team scope
resource "select_usage_group_set" "test_team" {
  count = var.enable_usage_group_tests ? 1 : 0

  name    = "${var.usage_group_set_name}-team"
  order   = 2
  team_id = var.test_team_id
}

# Usage group set with SELECT organization scope (no scope fields)
resource "select_usage_group_set" "test_select_org" {
  count = var.enable_usage_group_tests ? 1 : 0

  name  = "${var.usage_group_set_name}-select-org"
  order = 3
  # No scope fields = SELECT organization scope
}

# Basic usage group
resource "select_usage_group" "test_basic" {
  count = var.enable_usage_group_tests ? 1 : 0

  name                   = "${var.usage_group_name}${var.usage_group_name_suffix}"
  order                  = var.usage_group_order
  budget                 = var.usage_group_budget
  usage_group_set_id     = select_usage_group_set.test_org[0].id
  filter_expression_json = var.simple_filter_expression_json
}

# Usage group with budget
resource "select_usage_group" "test_with_budget" {
  count = var.enable_usage_group_tests ? 1 : 0

  name                   = "${var.usage_group_name}-with-budget"
  order                  = var.usage_group_order + 1
  budget                 = 100.0
  usage_group_set_id     = select_usage_group_set.test_org[0].id
  filter_expression_json = var.simple_filter_expression_json
}

# Usage group with complex filter
resource "select_usage_group" "test_complex_filter" {
  count = var.enable_usage_group_tests ? 1 : 0

  name                   = "${var.usage_group_name}-complex"
  order                  = var.usage_group_order + 2
  budget                 = null
  usage_group_set_id     = select_usage_group_set.test_org[0].id
  filter_expression_json = var.complex_filter_expression_json
}

# Snowflake account. count keeps it out of the way of every other test: with
# enable_snowflake_account_tests unset there is no resource and no API call, so
# provider.tftest.hcl and `terraform validate` run without Snowflake credentials.
resource "select_snowflake_account" "test" {
  count = var.enable_snowflake_account_tests ? 1 : 0

  id   = var.snowflake_account_id
  name = "${var.snowflake_account_name}${var.snowflake_account_name_suffix}"

  credentials = {
    authentication_method = "key_pair"
    username              = var.snowflake_username
    private_key           = var.snowflake_private_key
  }

  role                            = var.snowflake_role
  warehouse                       = var.snowflake_warehouse
  export_storage_integration_name = var.snowflake_export_storage_integration_name
  sync_enabled                    = var.snowflake_sync_enabled
}

# Databricks connection. count keeps it out of the way of every other test: with
# enable_databricks_connection_tests unset there is no resource and no API call,
# so provider.tftest.hcl and `terraform validate` run without Databricks
# credentials.
resource "select_databricks_connection" "test" {
  count = var.enable_databricks_connection_tests ? 1 : 0

  name = "${var.databricks_connection_name}${var.databricks_connection_name_suffix}"

  databricks_account_id = var.databricks_account_id
  primary_workspace_url = var.databricks_workspace_url
  warehouse_id          = var.databricks_warehouse_id

  credentials = {
    client_id     = var.databricks_client_id
    client_secret = var.databricks_client_secret
  }

  sync_enabled = var.databricks_sync_enabled
}

# BigQuery connection. count keeps it out of the way of every other test: with
# enable_bigquery_connection_tests unset there is no resource and no API call,
# so provider.tftest.hcl and `terraform validate` run without GCP credentials.
resource "select_bigquery_connection" "test" {
  count = var.enable_bigquery_connection_tests ? 1 : 0

  name = "${var.bigquery_connection_name}${var.bigquery_connection_name_suffix}"

  gcp_project_id      = var.bigquery_gcp_project_id
  bigquery_dataset_id = var.bigquery_dataset_id
  billing_account_id  = var.bigquery_billing_account_id
  service_account     = var.bigquery_service_account

  sync_enabled = var.bigquery_sync_enabled
}

# AWS connection. count keeps it out of the way of every other test: with
# enable_aws_connection_tests unset there is no resource and no API call, so
# provider.tftest.hcl and `terraform validate` run without AWS credentials.
resource "select_aws_connection" "test" {
  count = var.enable_aws_connection_tests ? 1 : 0

  name = "${var.aws_connection_name}${var.aws_connection_name_suffix}"

  aws_account_id = var.aws_account_id
  s3_bucket      = var.aws_s3_bucket
  s3_prefix      = var.aws_s3_prefix
  region         = var.aws_region

  credentials = {
    role_arn = var.aws_role_arn
  }

  sync_enabled = var.aws_sync_enabled
}

# Azure connection, and the federation setup its app's credential trusts.
# count keeps both out of the way of every other test: with
# enable_azure_connection_tests unset there is no API call, so
# provider.tftest.hcl and `terraform validate` run without an Azure tenant.
data "select_azure_federation_setup" "test" {
  count = var.enable_azure_connection_tests ? 1 : 0
}

resource "select_azure_connection" "test" {
  count = var.enable_azure_connection_tests ? 1 : 0

  name = "${var.azure_connection_name}${var.azure_connection_name_suffix}"

  tenant_id       = var.azure_tenant_id
  client_id       = var.azure_client_id
  storage_account = var.azure_storage_account
  container       = var.azure_container
  path_prefix     = var.azure_path_prefix

  sync_enabled = var.azure_sync_enabled
}

# Budget. count keeps it out of the way of every other test: with
# enable_budget_tests unset there is no resource and no API call, so
# provider.tftest.hcl and `terraform validate` run without a budgets:write
# scope on the API key. Unlike the five connection resources above, creating a
# budget makes no call to an external system — SELECT stores the definition
# directly — so amount, period and the filter are literals rather than
# variables: nothing about them depends on a fixture only CI or a local
# operator can supply.
resource "select_budget" "test" {
  count = var.enable_budget_tests ? 1 : 0

  name   = "${var.budget_name}${var.budget_name_suffix}"
  amount = 1000

  period = {
    schedule_type = "monthly"
    start_date    = "2026-01-01"
  }

  filter_expression_json = var.simple_filter_expression_json
}

# Team, one member and a lookup of the team by name. count keeps them out of
# the way of every other test: with enable_team_tests unset there is no
# resource and no API call.
#
# The data source refers to the managed team, so Terraform reads it during
# apply, after the team is created or renamed, and not during plan.
resource "select_team" "test" {
  count = var.enable_team_tests ? 1 : 0

  name                = "${var.team_name}${var.team_name_suffix}"
  default_member_role = var.team_default_member_role
}

resource "select_team_member" "test" {
  count = var.enable_team_tests ? 1 : 0

  team_id    = select_team.test[0].id
  type       = "user"
  identifier = var.team_member_email
  role       = var.team_member_role
}

data "select_team" "test" {
  count = var.enable_team_tests ? 1 : 0

  name = select_team.test[0].name
}

# Role grants: one team role, one user role and one default role. count keeps
# them out of the way of every other test. The suite makes its own team and
# usage group, so the grants have something to apply to that no other test
# uses.
resource "select_usage_group_set" "role" {
  count = var.enable_role_tests ? 1 : 0

  name  = "${var.role_name_prefix}-set"
  order = 1
}

resource "select_usage_group" "role" {
  count = var.enable_role_tests ? 1 : 0

  name                   = "${var.role_name_prefix}-group"
  order                  = 1
  usage_group_set_id     = select_usage_group_set.role[0].id
  filter_expression_json = var.simple_filter_expression_json
}

resource "select_team" "role" {
  count = var.enable_role_tests ? 1 : 0

  name = "${var.role_name_prefix}-team"
}

# A usage_group scope accepts only viewer. With team_role_on_usage_group
# false, the scope is omitted, which means the whole organization.
resource "select_team_role" "test" {
  count = var.enable_role_tests ? 1 : 0

  team_id = select_team.role[0].id
  role    = "viewer"
  scope = var.team_role_on_usage_group ? {
    type = "usage_group"
    id   = select_usage_group.role[0].id
  } : null
}

# No scope: the grant applies to the whole organization.
resource "select_user_role" "test" {
  count = var.enable_role_tests ? 1 : 0

  email = var.role_user_email
  role  = var.user_role_role
}

# Scoped to the suite's own usage group, so the grant gives every member of the
# test organization access to nothing else. The sweep finds a leaked one by
# that usage group.
resource "select_default_role" "test" {
  count = var.enable_role_tests ? 1 : 0

  role = "viewer"
  scope = {
    type = "usage_group"
    id   = select_usage_group.role[0].id
  }
}

# The users list is read-only. The role suite already needs the users scopes,
# so it reads the list: once in full, and once filtered to the user role email
# in upper case. That email is not a real user, so the filtered list can be
# empty.
data "select_users" "all" {
  count = var.enable_role_tests ? 1 : 0
}

data "select_users" "role_user" {
  count = var.enable_role_tests ? 1 : 0

  emails = [upper(var.role_user_email)]
}

# An SSO group with two roles: one on the whole organization, and viewer on
# the suite's own usage group. A team takes the group as a member by its name.
# count keeps them out of the way of every other test.
resource "select_usage_group_set" "sso_group" {
  count = var.enable_sso_group_tests ? 1 : 0

  name  = "${var.sso_group_name_prefix}-set"
  order = 1
}

resource "select_usage_group" "sso_group" {
  count = var.enable_sso_group_tests ? 1 : 0

  name                   = "${var.sso_group_name_prefix}-group"
  order                  = 1
  usage_group_set_id     = select_usage_group_set.sso_group[0].id
  filter_expression_json = var.simple_filter_expression_json
}

resource "select_team" "sso_group" {
  count = var.enable_sso_group_tests ? 1 : 0

  name = "${var.sso_group_name_prefix}-team"
}

resource "select_sso_group" "test" {
  count = var.enable_sso_group_tests ? 1 : 0

  name = "${var.sso_group_name_prefix}-idp-group${var.sso_group_name_suffix}"
  roles = [
    { role = var.sso_group_roles_updated ? "monitor_editor" : "editor" },
    {
      role = "viewer"
      scope = {
        type = "usage_group"
        id   = select_usage_group.sso_group[0].id
      }
    },
  ]
}

# A rename of the group changes the identifier, which replaces the member.
resource "select_team_member" "sso_group" {
  count = var.enable_sso_group_tests ? 1 : 0

  team_id    = select_team.sso_group[0].id
  type       = "sso_group"
  identifier = select_sso_group.test[0].name
  role       = "viewer"
}

# Outputs for verification. one() rather than [0]: these are unconditional, so
# they're still evaluated — and would error on an out-of-range index — when a
# connection suite runs with enable_usage_group_tests left at its default false.
output "usage_group_set_id" {
  value = one(select_usage_group_set.test_org[*].id)
}

output "usage_group_set_name" {
  value = one(select_usage_group_set.test_org[*].name)
}

output "basic_usage_group_id" {
  value = one(select_usage_group.test_basic[*].id)
}

output "basic_usage_group_name" {
  value = one(select_usage_group.test_basic[*].name)
}

output "usage_group_with_budget_id" {
  value = one(select_usage_group.test_with_budget[*].id)
}

output "usage_group_complex_filter_id" {
  value = one(select_usage_group.test_complex_filter[*].id)
}

output "team_usage_group_set_id" {
  value = one(select_usage_group_set.test_team[*].id)
}

output "select_org_usage_group_set_id" {
  value = one(select_usage_group_set.test_select_org[*].id)
}

# The ids SELECT assigned, so a later run block can assert an update kept the
# same resource. one() returns null rather than failing when the corresponding
# enable_* variable is off and the resource has no instances. Snowflake needs no
# equivalent: its id is the account identifier the configuration supplies, so the
# test compares against that directly.
output "databricks_connection_id" {
  value = one(select_databricks_connection.test[*].id)
}

output "bigquery_connection_id" {
  value = one(select_bigquery_connection.test[*].id)
}

output "aws_connection_id" {
  value = one(select_aws_connection.test[*].id)
}

output "azure_connection_id" {
  value = one(select_azure_connection.test[*].id)
}

output "budget_id" {
  value = one(select_budget.test[*].id)
}

output "team_id" {
  value = one(select_team.test[*].id)
}

output "team_member_id" {
  value = one(select_team_member.test[*].id)
}

output "team_role_id" {
  value = one(select_team_role.test[*].id)
}

output "user_role_id" {
  value = one(select_user_role.test[*].id)
}

output "default_role_id" {
  value = one(select_default_role.test[*].id)
}

output "sso_group_team_member_id" {
  value = one(select_team_member.sso_group[*].id)
}

# Alert integrations, destinations and a monitor. The monitor is disabled, so
# SELECT never runs it and sends nothing to the example.com address or the
# dummy webhook URL.
#
# The email integration is read, not managed. The test organization must have
# email enabled. Other destinations in the organization use it, so SELECT
# refuses to disable it, and a destroy of a managed integration fails. The MS
# Teams integration is managed, to test the select_alert_integration resource.
resource "select_alert_integration" "ms_teams" {
  count = var.enable_monitor_tests ? 1 : 0

  integration_type = "ms_teams_webhook"
}

data "select_alert_integration" "email" {
  count = var.enable_monitor_tests ? 1 : 0

  integration_type = "email"
}

resource "select_email_alert_destination" "test" {
  count = var.enable_monitor_tests ? 1 : 0

  integration_id = data.select_alert_integration.email[0].id
  email_address  = "${var.monitor_name}@example.com"
}

resource "select_ms_teams_alert_destination" "test" {
  count = var.enable_monitor_tests ? 1 : 0

  integration_id = select_alert_integration.ms_teams[0].id
  channel        = "${var.monitor_name}-teams${var.monitor_teams_channel_suffix}"
  webhook_url    = "https://example.webhook.office.com/webhookb2/terraform-test"
}

resource "select_budget" "monitor" {
  count = var.enable_monitor_tests ? 1 : 0

  name   = "${var.monitor_name}-budget"
  amount = 1000

  period = {
    schedule_type = "monthly"
    start_date    = "2026-01-01"
  }
}

resource "select_monitor" "test" {
  count = var.enable_monitor_tests ? 1 : 0

  name        = "${var.monitor_name}${var.monitor_name_suffix}"
  data_source = "budget"
  state       = "disabled"
  schedule    = "daily"
  budget_id   = select_budget.monitor[0].id

  destination_ids = [
    select_email_alert_destination.test[0].id,
    select_ms_teams_alert_destination.test[0].id,
  ]

  notification_frequency_config = {
    frequency_type = "on_trigger"
  }

  trigger_config = {
    type = "budget_threshold"
    thresholds = [
      {
        metric = "actual_spend"
        unit   = "percent"
        value  = var.monitor_threshold
      },
    ]
  }

  message_config_json = jsonencode({
    sections = [
      { section_type = "title" },
    ]
  })
}

output "monitor_id" {
  value = one(select_monitor.test[*].id)
}

output "email_alert_destination_id" {
  value = one(select_email_alert_destination.test[*].id)
}

output "ms_teams_alert_destination_id" {
  value = one(select_ms_teams_alert_destination.test[*].id)
}
