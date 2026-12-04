// SPDX-License-Identifier: MPL-2.0

package provider

import (
	"terraform-provider-select/internal/provider/resource_azure_connection"

	"github.com/hashicorp/terraform-plugin-framework/resource"
)

func NewAzureConnectionResource() resource.Resource {
	return &v2Resource[resource_azure_connection.AzureConnectionModel, azureConnectionResponse]{
		typeNameSuffix:     "_azure_connection",
		schema:             resource_azure_connection.AzureConnectionResourceSchema,
		errors:             azureConnectionErrors,
		specificDiagnostic: azureConnectionSpecificDiagnostic,
		collectionEndpoint: func(*resource_azure_connection.AzureConnectionModel) string { return azureAccountsEndpoint },
		itemEndpoint: func(m *resource_azure_connection.AzureConnectionModel) string {
			return azureConnectionEndpoint(m.Id.ValueString())
		},
		identity: func(m *resource_azure_connection.AzureConnectionModel) v2Identity {
			return v2Identity{Id: m.Id, Etag: m.Etag}
		},
		createPayload: v2Payload(buildAzureConnectionCreate),
		updatePayload: v2Patch(buildAzureConnectionUpdate),
		applyResponse: applyAzureConnectionResponse,
	}
}
