locals {
  resource_group_id = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}"
  managed_resource_group_id = format(
    "/subscriptions/%s/resourceGroups/%s",
    var.subscription_id,
    var.managed_resource_group_name
  )
}

resource "azapi_resource" "workspace" {
  type      = "Microsoft.Databricks/workspaces@2026-01-01"
  name      = var.workspace_name
  parent_id = local.resource_group_id
  location  = var.location
  tags      = var.tags

  body = {
    sku = {
      name = "premium"
    }
    properties = {
      managedResourceGroupId = local.managed_resource_group_id
      computeMode            = "Hybrid"
      parameters = {
        enableNoPublicIp = {
          value = true
        }
      }
      defaultCatalog = {
        initialType = "UnityCatalog"
        initialName = ""
      }
    }
  }

  response_export_values = ["properties.workspaceUrl"]

  lifecycle {
    precondition {
      condition     = lower(var.managed_resource_group_name) != lower(var.resource_group_name)
      error_message = "The managed resource group must be separate from the workspace resource group."
    }
  }
}
