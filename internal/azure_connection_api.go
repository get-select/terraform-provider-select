// SPDX-License-Identifier: MPL-2.0

package provider

import (
	"context"
	"fmt"
	"net/http"
	"terraform-provider-select/internal/provider/resource_azure_connection"

	"github.com/hashicorp/terraform-plugin-framework/diag"
	"github.com/hashicorp/terraform-plugin-framework/types"
)

// Azure connections live on the v2 API, where the resource is called an Azure
// account and the collection is /azure-accounts. See v2_api.go for the
// conventions every resource on that surface shares.
const azureAccountsEndpoint = "/v2/azure-accounts"

func azureConnectionEndpoint(id string) string {
	return fmt.Sprintf("%s/%s", azureAccountsEndpoint, id)
}

// azureConnectionErrors words the failures every v2 resource can hit. The
// scopes are the ones an API key can hold: the API also accepts the narrower
// azure_accounts scopes, but a key can't be issued them yet.
var azureConnectionErrors = v2ErrorFormat{
	Noun:       "Azure Connection",
	Subject:    "the connection",
	Object:     "the Azure connection",
	ReadScope:  "connections:read",
	WriteScope: "connections:write",
}

// The `field` values the API sends on a 409. The two duplicate rules both carry
// the issue already_connected, so the field is what tells them apart. A name
// already used by another connection arrives as fieldName.
const (
	fieldExportScopeId = "export_scope_id"
	fieldPathPrefix    = "path_prefix"
)

// azureConnectionCreatePayload mirrors AzureAccountCreate. sync_enabled has a
// schema default, so the plan always carries a value for it.
type azureConnectionCreatePayload struct {
	Name           string `json:"name"`
	TenantId       string `json:"tenant_id"`
	ClientId       string `json:"client_id"`
	StorageAccount string `json:"storage_account"`
	Container      string `json:"container"`
	PathPrefix     string `json:"path_prefix"`
	SyncEnabled    bool   `json:"sync_enabled"`
}

// azureConnectionUpdatePayload mirrors AzureAccountUpdate, a JSON Merge Patch
// body where an omitted field is left unchanged.
//
// Every field is omitted when it hasn't changed. None can be cleared, so no
// field has to reach the API as a null. And SELECT checks the location against
// Azure again whenever tenant_id, client_id, storage_account, container or
// path_prefix is present in the patch, so sending them unconditionally would
// turn a rename into a live round trip to Azure.
type azureConnectionUpdatePayload struct {
	Name           *string `json:"name,omitempty"`
	TenantId       *string `json:"tenant_id,omitempty"`
	ClientId       *string `json:"client_id,omitempty"`
	StorageAccount *string `json:"storage_account,omitempty"`
	Container      *string `json:"container,omitempty"`
	PathPrefix     *string `json:"path_prefix,omitempty"`
	SyncEnabled    *bool   `json:"sync_enabled,omitempty"`
}

// azureConnectionResponse mirrors AzureAccount.
type azureConnectionResponse struct {
	Id                     string  `json:"id"`
	Etag                   string  `json:"etag"`
	Name                   string  `json:"name"`
	ConnectionId           string  `json:"connection_id"`
	TenantId               string  `json:"tenant_id"`
	ClientId               string  `json:"client_id"`
	StorageAccount         string  `json:"storage_account"`
	Container              string  `json:"container"`
	PathPrefix             string  `json:"path_prefix"`
	ExportScopeId          string  `json:"export_scope_id"`
	SyncEnabled            bool    `json:"sync_enabled"`
	AddedByEmail           *string `json:"added_by_email"`
	LastSuccessfulSyncTime *string `json:"last_successful_sync_time"`
	CreateTime             string  `json:"create_time"`
	UpdateTime             string  `json:"update_time"`
}

func buildAzureConnectionCreate(plan *resource_azure_connection.AzureConnectionModel) *azureConnectionCreatePayload {
	return &azureConnectionCreatePayload{
		Name:           plan.Name.ValueString(),
		TenantId:       plan.TenantId.ValueString(),
		ClientId:       plan.ClientId.ValueString(),
		StorageAccount: plan.StorageAccount.ValueString(),
		Container:      plan.Container.ValueString(),
		PathPrefix:     plan.PathPrefix.ValueString(),
		SyncEnabled:    plan.SyncEnabled.ValueBool(),
	}
}

// buildAzureConnectionUpdate carries only the fields whose configured value
// differs from what state records. See azureConnectionUpdatePayload.
func buildAzureConnectionUpdate(plan, state *resource_azure_connection.AzureConnectionModel) *azureConnectionUpdatePayload {
	return &azureConnectionUpdatePayload{
		Name:           changedString(plan.Name, state.Name),
		TenantId:       changedString(plan.TenantId, state.TenantId),
		ClientId:       changedString(plan.ClientId, state.ClientId),
		StorageAccount: changedString(plan.StorageAccount, state.StorageAccount),
		Container:      changedString(plan.Container, state.Container),
		PathPrefix:     changedString(plan.PathPrefix, state.PathPrefix),
		SyncEnabled:    changedBool(plan.SyncEnabled, state.SyncEnabled),
	}
}

// applyAzureConnectionResponse writes an API response onto the model. SELECT
// stores every field exactly as given and returns it unchanged, so nothing goes
// through a preserveEquivalent* helper.
func applyAzureConnectionResponse(
	ctx context.Context,
	model *resource_azure_connection.AzureConnectionModel,
	source *resource_azure_connection.AzureConnectionModel,
	connection *azureConnectionResponse,
) diag.Diagnostics {
	model.Id = types.StringValue(connection.Id)
	model.Etag = types.StringValue(connection.Etag)
	model.Name = types.StringValue(connection.Name)
	model.ConnectionId = types.StringValue(connection.ConnectionId)
	model.TenantId = types.StringValue(connection.TenantId)
	model.ClientId = types.StringValue(connection.ClientId)
	model.StorageAccount = types.StringValue(connection.StorageAccount)
	model.Container = types.StringValue(connection.Container)
	model.PathPrefix = types.StringValue(connection.PathPrefix)
	model.ExportScopeId = types.StringValue(connection.ExportScopeId)
	model.SyncEnabled = types.BoolValue(connection.SyncEnabled)
	model.AddedByEmail = stringValue(connection.AddedByEmail)
	model.LastSuccessfulSyncTime = stringValue(connection.LastSuccessfulSyncTime)
	model.CreateTime = types.StringValue(connection.CreateTime)
	model.UpdateTime = types.StringValue(connection.UpdateTime)
	return nil
}

// azureConnectionAPIDiagnostic turns an API failure into the most useful
// diagnostic available for it: the checks that did not pass when SELECT ran
// them against Azure, an explanation of the ETag contract for a precondition
// failure, and the problem document's detail otherwise.
func azureConnectionAPIDiagnostic(operation string, apiErr *apiError) diag.Diagnostic {
	return azureConnectionErrors.diagnostic(operation, apiErr, azureConnectionSpecificDiagnostic)
}

// azureConnectionSpecificDiagnostic is this resource's own opinion about an API
// failure: the several situations a 409 covers. Everything else is worded the
// same for every v2 resource, so v2ErrorFormat.diagnostic handles it.
func azureConnectionSpecificDiagnostic(operation string, apiErr *apiError) diag.Diagnostic {
	if apiErr.StatusCode != http.StatusConflict {
		return nil
	}
	switch apiErr.field() {
	case fieldExportScopeId:
		return diag.NewErrorDiagnostic(
			"Billing Scope Already Connected",
			fmt.Sprintf("SELECT could not %s because another connection already reads an export of "+
				"this billing scope, and connecting it twice would count its cost twice. Bring the "+
				"existing connection under Terraform with `terraform import` instead of adding it "+
				"again.\n\n%s", operation, apiErr.Detail),
		)
	case fieldPathPrefix:
		return diag.NewErrorDiagnostic(
			"Export Location Already Connected",
			fmt.Sprintf("SELECT could not %s because another connection already reads this storage "+
				"account, container and path. Point this one at a different export, or bring the "+
				"existing connection under Terraform with `terraform import`.\n\n%s",
				operation, apiErr.Detail),
		)
	case fieldName:
		return diag.NewErrorDiagnostic(
			"Connection Name Already Exists",
			fmt.Sprintf("SELECT could not %s because another connection is already named that. "+
				"Connection names must be unique within an organization; choose a different "+
				"name.\n\n%s", operation, apiErr.Detail),
		)
	default:
		return nil
	}
}
