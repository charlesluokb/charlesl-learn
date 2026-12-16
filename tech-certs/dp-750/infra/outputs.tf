output "workspace_id" {
  description = "Azure resource ID of the Databricks workspace."
  value       = azapi_resource.workspace.id
}

output "workspace_url" {
  description = "URL of the Databricks workspace."
  value       = "https://${azapi_resource.workspace.output.properties.workspaceUrl}"
}
