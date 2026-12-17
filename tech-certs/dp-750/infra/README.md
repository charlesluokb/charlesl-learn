# Azure Databricks sandbox

This Terraform configuration creates a Premium Azure Databricks workspace in an
existing resource group. Like the ARM templates, it uses Hybrid compute, enables
secure cluster connectivity (no public IPs on classic compute), and requests
`UnityCatalog` as the initial default catalog type. The initial catalog name is
left empty: Azure chooses a workspace-derived name. `UnityCatalog` is the type,
not the catalog's literal name.

The workspace API initializes the catalog when the workspace is created; it is
not a separate Terraform-managed catalog resource. Unity Catalog enablement and
metastore availability depend on the Databricks account and region. See
[Unity Catalog automatic enablement](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/enable-workspaces).

## Prerequisites

- Terraform 1.7 or later and Azure CLI.
- An Azure subscription and existing resource group. The deployer needs
  permission to create the workspace and its managed resource group, and
  register the `Microsoft.Databricks` resource provider if necessary.
- A **new**, unused managed resource group name. Azure Databricks creates and
  manages this separate resource group; do not create or modify it yourself.

## Deploy

```sh
az login
az account set --subscription "<subscription-id>"
terraform init
terraform plan \
  -var="subscription_id=<subscription-id>" \
  -var="resource_group_name=<existing-resource-group>" \
  -var="workspace_name=<new-workspace-name>" \
  -var="managed_resource_group_name=<new-managed-resource-group-name>" \
  -out=workspace.tfplan
terraform apply workspace.tfplan
```

Run these commands from this directory. The default region is `uksouth`; use
`-var="location=<region>"` to override it. Review the plan before applying.
The deployment creates billable Azure resources. Terraform keeps state locally
by default; protect the state file and use an appropriate remote backend for
shared deployments.

`terraform destroy` removes the workspace and its managed resources, including
data stored there. The pre-existing resource group is not managed by this
configuration.

To destroy a named workspace managed by the current Terraform state, set
`SB_SUB_ID`, `DATABRICKS_RG_NAME`, and `MANAGED_WS_NAME` in `.env` or your
environment, install `jq`, and run from this directory:

```sh
./tf-plan-apply.sh destroy dp750-sbox-trial-ws
```

The script checks the workspace name, subscription, and resource group against
the state before showing Terraform's destroy plan and asking for confirmation.
It targets the workspace resource; Terraform may also include resources that
depend on it. Review the entire plan carefully. The script cannot destroy a
workspace that is not in the current state. The workspace's managed resources
and data will be deleted; the existing resource group is not managed here.

For offline configuration tests, run `terraform test` after `terraform init`.
These mocked tests do not verify Azure permissions or actual provisioning.
