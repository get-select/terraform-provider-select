terraform {
  required_providers {
    select = {
      source  = "get-select/select"
      version = "~> 0.1"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

variable "select_api_key" {
  type      = string
  sensitive = true
}

variable "select_organization_id" {
  type = string
}

variable "azure_subscription_id" {
  description = "The subscription the storage account is in."
  type        = string
}

variable "storage_account_name" {
  description = "The storage account the FOCUS cost export writes to."
  type        = string
}

variable "storage_account_resource_group" {
  description = "The resource group the storage account is in."
  type        = string
}

variable "container_name" {
  description = "The container the export writes to."
  type        = string
}

variable "export_path" {
  description = "The export's directory followed by the export's name, such as focus/select-focus-cost."
  type        = string
}

provider "select" {
  api_key         = var.select_api_key
  organization_id = var.select_organization_id
}

provider "azuread" {}

provider "azurerm" {
  features {}
  subscription_id = var.azure_subscription_id
}

data "azuread_client_config" "current" {}

data "azurerm_storage_account" "export" {
  name                = var.storage_account_name
  resource_group_name = var.storage_account_resource_group
}

# The values the app's federated credential needs. Reading them first means a
# missing value fails the plan, before anything is created in Azure.
data "select_azure_federation_setup" "this" {}

# The app registration SELECT signs in as, and its service principal, which the
# role assignment below is made to.
resource "azuread_application" "select" {
  display_name = "SELECT cost export reader"
  owners       = [data.azuread_client_config.current.object_id]
}

resource "azuread_service_principal" "select" {
  client_id = azuread_application.select.client_id
  owners    = [data.azuread_client_config.current.object_id]
}

# Trusts SELECT's identity, so SELECT can sign in as the app with no secret.
resource "azuread_application_federated_identity_credential" "select" {
  application_id = azuread_application.select.id
  display_name   = "select"
  description    = "Lets SELECT read the cost export."

  issuer    = data.select_azure_federation_setup.this.issuer
  subject   = data.select_azure_federation_setup.this.subject
  audiences = [data.select_azure_federation_setup.this.audience]
}

# Read access to the container the export writes to, and nothing else.
resource "azurerm_role_assignment" "select_reads_exports" {
  scope                = "${data.azurerm_storage_account.export.id}/blobServices/default/containers/${var.container_name}"
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = azuread_service_principal.select.object_id
}

# Azure can take a few minutes to apply a new role assignment, and creating the
# connection checks access straight away.
resource "time_sleep" "role_assignment_propagation" {
  create_duration = "3m"

  depends_on = [
    azuread_application_federated_identity_credential.select,
    azurerm_role_assignment.select_reads_exports,
  ]
}

resource "select_azure_connection" "this" {
  name = "Azure billing"

  tenant_id       = data.azuread_client_config.current.tenant_id
  client_id       = azuread_application.select.client_id
  storage_account = var.storage_account_name
  container       = var.container_name
  path_prefix     = var.export_path

  depends_on = [time_sleep.role_assignment_propagation]
}

output "azure_connection_id" {
  value = select_azure_connection.this.id
}

output "billing_scope" {
  value = select_azure_connection.this.export_scope_id
}
