variable "subscription_id" {
  description = "Azure subscription ID in which the workspace will be created."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing resource group for the workspace."
  type        = string
}

variable "workspace_name" {
  description = "Name of the new Azure Databricks workspace."
  type        = string
}

variable "managed_resource_group_name" {
  description = "Name of the new resource group that Azure Databricks will manage; it must not already exist."
  type        = string
}

variable "location" {
  description = "Azure region for the workspace."
  type        = string
  default     = "uksouth"
}

variable "tags" {
  description = "Tags applied to the workspace."
  type        = map(string)
  default = {
    purpose = "training"
    env     = "sbox"
  }
}
