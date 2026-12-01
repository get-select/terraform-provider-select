# SELECT reads an Azure billing scope's spend out of a FOCUS cost export in
# Parquet. It signs in as the app registration named here, through a federated
# credential on the app that uses the values select_azure_federation_setup
# returns. The app needs Storage Blob Data Reader on the container.
resource "select_azure_connection" "production" {
  name = "Acme Production"

  tenant_id       = "5b1f5c2e-9d4a-4c6b-8e3f-0a1b2c3d4e5f"
  client_id       = "0d1e2f3a-4b5c-6d7e-8f9a-0b1c2d3e4f5a"
  storage_account = "acmecostexports"
  container       = "cost-exports"

  # The export's directory followed by the export's name.
  path_prefix = "focus/select-focus-cost"
}

# Hold off syncing until the connection has been reviewed.
resource "select_azure_connection" "sandbox" {
  name = "Acme Sandbox"

  tenant_id       = "5b1f5c2e-9d4a-4c6b-8e3f-0a1b2c3d4e5f"
  client_id       = "0d1e2f3a-4b5c-6d7e-8f9a-0b1c2d3e4f5a"
  storage_account = "acmecostexports"
  container       = "cost-exports"
  path_prefix     = "focus/select-focus-cost-sandbox"

  sync_enabled = false
}
