# The values a federated credential on an Entra app registration needs so
# SELECT can sign in as the app.
data "select_azure_federation_setup" "this" {}

resource "azuread_application_federated_identity_credential" "select" {
  application_id = "/applications/00000000-0000-0000-0000-000000000000"
  display_name   = "select"
  description    = "Lets SELECT read the cost export."

  issuer    = data.select_azure_federation_setup.this.issuer
  subject   = data.select_azure_federation_setup.this.subject
  audiences = [data.select_azure_federation_setup.this.audience]
}
