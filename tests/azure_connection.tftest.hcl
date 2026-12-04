# SPDX-License-Identifier: MPL-2.0

# Azure connection tests.
#
# These are separate from provider.tftest.hcl because creating a connection makes
# SELECT sign in to the tenant by federation and read the FOCUS cost export for
# real: the app registration's federated credential has to trust SELECT, the app
# has to be able to read the container, and the connection is added to and
# removed from the target organization. Run with `make test-azure` once the
# TF_VAR_azure_* variables are set, or let CI run it from the values it holds as
# secrets.
#
# Which fields a patch carries is settled before anything reaches the API, and is
# covered by the Go tests in internal/. What only a live run can show is that the
# connection round-trips: that the values SELECT records, including the billing
# scope it reads from the export, land in state, that a rename is an update
# rather than a replacement, and that removing the connection reaches the API.

variables {
  enable_azure_connection_tests = true
  # This suite shares tests/main.tf's root module with provider.tftest.hcl, so
  # every apply here would otherwise also create the usage group resources that
  # file needs.
  enable_usage_group_tests = false
}

# The connection is added with the location SELECT checked, the billing scope it
# read from the export, and the ETag every later write depends on.
run "create_azure_connection" {
  command = apply

  assert {
    condition     = data.select_azure_federation_setup.test[0].audience != ""
    error_message = "The federation setup should give the audience the app's federated credential uses"
  }

  assert {
    condition     = select_azure_connection.test[0].name == var.azure_connection_name
    error_message = "Connection name should match expected value"
  }

  assert {
    condition     = select_azure_connection.test[0].id != ""
    error_message = "SELECT should assign an ID when the connection is added"
  }

  assert {
    condition     = select_azure_connection.test[0].etag != ""
    error_message = "ETag should be set after creation; updates and deletes require it"
  }

  assert {
    condition     = select_azure_connection.test[0].storage_account == var.azure_storage_account
    error_message = "The configured storage account should be recorded"
  }

  assert {
    condition     = select_azure_connection.test[0].path_prefix == var.azure_path_prefix
    error_message = "The configured path prefix should be recorded"
  }

  assert {
    condition     = startswith(select_azure_connection.test[0].export_scope_id, "/")
    error_message = "SELECT should record the billing scope it read from the export"
  }

  # The schema declares the API's own default, so an unset value resolves at
  # plan time rather than staying unknown until after apply.
  assert {
    condition     = select_azure_connection.test[0].sync_enabled == true
    error_message = "sync_enabled should default to true"
  }
}

# A rename is an in-place update that makes no call to Azure, since name is not
# one of the fields that makes SELECT check the location again.
run "rename_azure_connection" {
  command = apply

  variables {
    azure_connection_name_suffix = "-renamed"
  }

  assert {
    condition     = select_azure_connection.test[0].name == "${var.azure_connection_name}-renamed"
    error_message = "The connection should have been renamed in place"
  }

  assert {
    condition     = select_azure_connection.test[0].id == run.create_azure_connection.azure_connection_id
    error_message = "A rename should not replace the connection"
  }
}

# Toggling sync touches only the parent connection record, so it too is an
# in-place update that makes no call to Azure.
run "disable_sync" {
  command = apply

  variables {
    azure_connection_name_suffix = "-renamed"
    azure_sync_enabled           = false
  }

  assert {
    condition     = select_azure_connection.test[0].sync_enabled == false
    error_message = "sync_enabled should follow the configuration"
  }
}

# Taking the connection out of the configuration destroys it. Terraform tears
# down whatever is left at the end of the file either way, but that teardown
# asserts nothing and swallows what it cannot remove; doing it as a run block
# means a delete the API refuses fails the test.
run "delete_azure_connection" {
  command = apply

  variables {
    azure_connection_name_suffix  = "-renamed"
    azure_sync_enabled            = false
    enable_azure_connection_tests = false
  }

  assert {
    condition     = length(select_azure_connection.test) == 0
    error_message = "The connection should have been destroyed"
  }
}
