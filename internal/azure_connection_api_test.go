// SPDX-License-Identifier: MPL-2.0

package provider

import (
	"strings"
	"testing"

	"terraform-provider-select/internal/provider/resource_azure_connection"

	"github.com/hashicorp/terraform-plugin-framework/types"
)

func azureConnection() resource_azure_connection.AzureConnectionModel {
	return resource_azure_connection.AzureConnectionModel{
		Id:             types.StringValue("5d0c9a2e-1b3f-4c6d-8e7f-9a0b1c2d3e4f"),
		Etag:           types.StringValue(`"abc123"`),
		Name:           types.StringValue("Acme Azure billing"),
		ConnectionId:   types.StringValue("8b2d1f0a-3c4e-4a5b-9c6d-7e8f9a0b1c2d"),
		TenantId:       types.StringValue("5b1f5c2e-9d4a-4c6b-8e3f-0a1b2c3d4e5f"),
		ClientId:       types.StringValue("0d1e2f3a-4b5c-6d7e-8f9a-0b1c2d3e4f5a"),
		StorageAccount: types.StringValue("acmecostexports"),
		Container:      types.StringValue("cost-exports"),
		PathPrefix:     types.StringValue("cost/select-focus-cost"),
		ExportScopeId:  types.StringValue("/subscriptions/00000000-0000-0000-0000-000000000000"),
		SyncEnabled:    types.BoolValue(true),
	}
}

// A create body carries every field the API requires, including sync_enabled,
// whose schema default means the plan always has a value for it. The export
// scope is read from the export, so it is never sent.
func TestAzureCreatePayloadCarriesEveryField(t *testing.T) {
	plan := azureConnection()

	payload := marshal(t, buildAzureConnectionCreate(&plan))

	want := map[string]any{
		"name":            "Acme Azure billing",
		"tenant_id":       "5b1f5c2e-9d4a-4c6b-8e3f-0a1b2c3d4e5f",
		"client_id":       "0d1e2f3a-4b5c-6d7e-8f9a-0b1c2d3e4f5a",
		"storage_account": "acmecostexports",
		"container":       "cost-exports",
		"path_prefix":     "cost/select-focus-cost",
		"sync_enabled":    true,
	}
	if len(payload) != len(want) {
		t.Errorf("the create body should hold exactly %d fields, got %v", len(want), payload)
	}
	for field, expected := range want {
		if payload[field] != expected {
			t.Errorf("%s should be %v, got %v", field, expected, payload[field])
		}
	}
}

// SELECT checks the location against Azure whenever an access field is present
// in the patch, so an update sends only what changed. A pointer to false is
// still a value and has to be sent.
func TestAzureUpdatePayloadSendsOnlyChangedFields(t *testing.T) {
	cases := map[string]struct {
		change func(*resource_azure_connection.AzureConnectionModel)
		want   map[string]any
	}{
		"rename": {
			change: func(m *resource_azure_connection.AzureConnectionModel) { m.Name = types.StringValue("Renamed") },
			want:   map[string]any{"name": "Renamed"},
		},
		"move the export": {
			change: func(m *resource_azure_connection.AzureConnectionModel) {
				m.Container = types.StringValue("cost-exports-v2")
				m.PathPrefix = types.StringValue("cost/select-focus-cost-v2")
			},
			want: map[string]any{"container": "cost-exports-v2", "path_prefix": "cost/select-focus-cost-v2"},
		},
		"disable sync": {
			change: func(m *resource_azure_connection.AzureConnectionModel) { m.SyncEnabled = types.BoolValue(false) },
			want:   map[string]any{"sync_enabled": false},
		},
		"nothing": {
			change: func(*resource_azure_connection.AzureConnectionModel) {},
			want:   map[string]any{},
		},
	}

	for name, tc := range cases {
		state := azureConnection()
		plan := azureConnection()
		tc.change(&plan)

		payload := marshal(t, buildAzureConnectionUpdate(&plan, &state))

		if len(payload) != len(tc.want) {
			t.Errorf("%s: the patch should hold only %v, got %v", name, tc.want, payload)
		}
		for field, expected := range tc.want {
			if payload[field] != expected {
				t.Errorf("%s: %s should be %v, got %v", name, field, expected, payload[field])
			}
		}
	}
}

// A failed setup check names the check and what to change, ahead of the status
// code.
func TestAzureValidationReportBecomesADiagnostic(t *testing.T) {
	body := `{
		"title": "Validation failed",
		"status": 422,
		"detail": "SELECT couldn't list the container.",
		"code": "validation_failed",
		"details": [{"field": "body", "issue": "check_failed:container_access"}],
		"validation_report": {
			"success": false,
			"checks": [
				{"id": "sign_in", "label": "Sign in", "status": "passed", "message": null},
				{"id": "container_access", "label": "Container access", "status": "failed",
				 "message": "Grant the app Storage Blob Data Reader on the container."},
				{"id": "export_manifest_discovery", "label": "Find the export", "status": "skipped",
				 "message": null}
			]
		}
	}`

	detail := azureConnectionAPIDiagnostic("add the Azure connection", newAPIError(422, body)).Detail()

	if !strings.Contains(detail, "Grant the app Storage Blob Data Reader on the container.") {
		t.Errorf("the diagnostic should carry the failing check's message, got: %s", detail)
	}
	if strings.Contains(detail, "Sign in") {
		t.Errorf("a check that passed should not be listed, got: %s", detail)
	}
}

// The duplicate rules both carry already_connected, so the field tells them
// apart, and each has its own remedy.
func TestAzureConflictDiagnosticsDifferByField(t *testing.T) {
	cases := map[string]struct{ field, issue, summary string }{
		"same billing scope":   {fieldExportScopeId, "already_connected", "Billing Scope Already Connected"},
		"same export location": {fieldPathPrefix, "already_connected", "Export Location Already Connected"},
		"same connection name": {fieldName, "name_already_exists", "Connection Name Already Exists"},
	}

	for name, tc := range cases {
		body := `{"detail": "Already connected.", "code": "conflict",
			"details": [{"field": "` + tc.field + `", "issue": "` + tc.issue + `"}]}`

		got := azureConnectionAPIDiagnostic("add the Azure connection", newAPIError(409, body))

		if got.Summary() != tc.summary {
			t.Errorf("%s: summary = %q, want %q", name, got.Summary(), tc.summary)
		}
	}
}

// A setup with a value missing can't make a working federated credential, so
// the data source fails rather than handing on an empty value.
func TestAzureFederationSetupUnavailable(t *testing.T) {
	subject, audience := "103634243005508304226", "select-azure:abc"
	cases := map[string]struct {
		response azureFederationSetupResponse
		wantErr  string
	}{
		"complete":       {azureFederationSetupResponse{"https://accounts.google.com", &subject, &audience}, ""},
		"no subject":     {azureFederationSetupResponse{"https://accounts.google.com", nil, &audience}, "this environment"},
		"no external ID": {azureFederationSetupResponse{"https://accounts.google.com", &subject, nil}, "external ID"},
	}

	for name, tc := range cases {
		got := azureFederationSetupUnavailable(tc.response)
		switch {
		case tc.wantErr == "" && got != nil:
			t.Errorf("%s: expected no error, got %s", name, got.Detail())
		case tc.wantErr != "" && (got == nil || !strings.Contains(got.Detail(), tc.wantErr)):
			t.Errorf("%s: expected an error mentioning %q, got %v", name, tc.wantErr, got)
		}
	}
}
