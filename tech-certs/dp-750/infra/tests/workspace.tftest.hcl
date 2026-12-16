mock_provider "azapi" {}

variables {
  subscription_id             = "00000000-0000-0000-0000-000000000000"
  resource_group_name         = "example-rg"
  workspace_name              = "example-workspace"
  managed_resource_group_name = "example-managed-rg"
}

run "workspace_configuration" {
  command = plan

  assert {
    condition     = azapi_resource.workspace.type == "Microsoft.Databricks/workspaces@2026-01-01"
    error_message = "The workspace must use the ARM template's API version."
  }

  assert {
    condition = (
      azapi_resource.workspace.body.properties.defaultCatalog.initialType == "UnityCatalog" &&
      azapi_resource.workspace.body.properties.defaultCatalog.initialName == ""
    )
    error_message = "The initial default catalog must use Unity Catalog and the workspace-derived name."
  }

  assert {
    condition = (
      azapi_resource.workspace.body.sku.name == "premium" &&
      azapi_resource.workspace.body.properties.computeMode == "Hybrid" &&
      azapi_resource.workspace.body.properties.parameters.enableNoPublicIp.value
    )
    error_message = "The workspace must match the template's premium, hybrid, no-public-IP settings."
  }

  assert {
    condition     = azapi_resource.workspace.body.properties.managedResourceGroupId == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-managed-rg"
    error_message = "The managed resource group ID must use the supplied subscription and name."
  }

  assert {
    condition = (
      azapi_resource.workspace.parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-rg" &&
      azapi_resource.workspace.name == "example-workspace" &&
      azapi_resource.workspace.location == "uksouth"
    )
    error_message = "The workspace must use the specified resource group and name and the default region."
  }
}

run "reject_same_resource_group" {
  command = plan

  variables {
    managed_resource_group_name = "EXAMPLE-RG"
  }

  expect_failures = [azapi_resource.workspace]
}
