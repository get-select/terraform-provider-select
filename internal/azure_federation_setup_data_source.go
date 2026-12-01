// SPDX-License-Identifier: MPL-2.0

package provider

import (
	"context"
	"net/http"

	"github.com/hashicorp/terraform-plugin-framework/datasource"
	"github.com/hashicorp/terraform-plugin-framework/datasource/schema"
	"github.com/hashicorp/terraform-plugin-framework/diag"
	"github.com/hashicorp/terraform-plugin-framework/types"
)

const azureFederationSetupEndpoint = azureAccountsEndpoint + "/federation-setup"

// azureFederationSetupDataSourceModel is the select_azure_federation_setup data
// source's shape. It is hand-written: the generator makes data sources from
// GET-by-id routes, and this one takes no input.
type azureFederationSetupDataSourceModel struct {
	Issuer   types.String `tfsdk:"issuer"`
	Subject  types.String `tfsdk:"subject"`
	Audience types.String `tfsdk:"audience"`
}

// azureFederationSetupResponse mirrors AzureFederationSetup. subject is null in
// an environment that can't sign in to Azure, and audience is null for an
// organization that has no external ID yet.
type azureFederationSetupResponse struct {
	Issuer   string  `json:"issuer"`
	Subject  *string `json:"subject"`
	Audience *string `json:"audience"`
}

func NewAzureFederationSetupDataSource() datasource.DataSource {
	return &v2DataSource[azureFederationSetupDataSourceModel]{
		typeNameSuffix: "_azure_federation_setup",
		schema:         azureFederationSetupDataSourceSchema,
		read:           readAzureFederationSetup,
	}
}

func azureFederationSetupDataSourceSchema(ctx context.Context) schema.Schema {
	return schema.Schema{
		Description: "The values the federated credential on a Microsoft Entra app registration " +
			"needs so SELECT can sign in as that app. Pass them to an " +
			"`azuread_application_federated_identity_credential` before adding a " +
			"`select_azure_connection` that uses the app.",
		Attributes: map[string]schema.Attribute{
			"issuer": schema.StringAttribute{
				Computed:    true,
				Description: "The federated credential's issuer.",
			},
			"subject": schema.StringAttribute{
				Computed:    true,
				Description: "The federated credential's subject identifier: the identity SELECT signs in with.",
			},
			"audience": schema.StringAttribute{
				Computed:    true,
				Description: "The federated credential's audience. It is the same for every app in the organization.",
			},
		},
	}
}

func readAzureFederationSetup(ctx context.Context, client *APIClient, model *azureFederationSetupDataSourceModel) diag.Diagnostics {
	var response azureFederationSetupResponse
	apiErr, diags := client.doRequest(ctx, http.MethodGet, azureFederationSetupEndpoint, nil, &response, requestOptions{})
	if diags.HasError() {
		return diags
	}
	if apiErr != nil {
		return diag.Diagnostics{azureConnectionErrors.diagnostic("read the Azure federation setup", apiErr, nil)}
	}
	if setupDiag := azureFederationSetupUnavailable(response); setupDiag != nil {
		return diag.Diagnostics{setupDiag}
	}

	model.Issuer = types.StringValue(response.Issuer)
	model.Subject = stringValue(response.Subject)
	model.Audience = stringValue(response.Audience)
	return nil
}

// azureFederationSetupUnavailable explains a setup with a value missing. A
// federated credential built from it would never let SELECT sign in, so this
// fails the plan rather than handing an empty value to the credential.
func azureFederationSetupUnavailable(response azureFederationSetupResponse) diag.Diagnostic {
	switch {
	case response.Subject == nil:
		return diag.NewErrorDiagnostic(
			"Azure Connections Unavailable",
			"SELECT can't sign in to Azure from this environment yet, so there is no subject for "+
				"a federated credential to trust.",
		)
	case response.Audience == nil:
		return diag.NewErrorDiagnostic(
			"Azure Connections Unavailable",
			"Your organization doesn't have an external ID yet, so there is no audience for a "+
				"federated credential to use. Contact SELECT support.",
		)
	default:
		return nil
	}
}
