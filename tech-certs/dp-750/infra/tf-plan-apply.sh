#!/usr/bin/env bash
set -euo pipefail

load_env() {
  local env_file="$1"
  if [[ -f "$env_file" ]]; then
    log "Loading environment variables from $env_file ..."
    set -o allexport
    source "$env_file"
    set +o allexport
  else
    log "Environment file $env_file not found. Skipping."
  fi
}

log() {
  local message="$1"
  echo "[INFO] $message"
}

destroy_workspace() {
  local workspace_name="$1"
  local workspace_id expected_id

  if ! command -v jq >/dev/null 2>&1; then
    echo "[ERROR] jq is required to inspect Terraform state." >&2
    return 1
  fi

  if ! workspace_id="$(terraform show -json | jq -er '
    [.values.root_module.resources[]? |
      select(.address == "azapi_resource.workspace") | .values.id] |
    if length == 1 and (.[0] | type == "string" and length > 0)
    then .[0] else error("workspace not found in Terraform state") end
  ')"; then
    echo "[ERROR] Could not read the managed workspace ID from Terraform state." >&2
    return 1
  fi

  expected_id="/subscriptions/$SB_SUB_ID/resourceGroups/$DATABRICKS_RG_NAME/providers/Microsoft.Databricks/workspaces/$workspace_name"
  if [[ "$(printf '%s' "$workspace_id" | tr '[:upper:]' '[:lower:]')" != \
        "$(printf '%s' "$expected_id" | tr '[:upper:]' '[:lower:]')" ]]; then
    echo "[ERROR] The requested workspace does not match the workspace in Terraform state." >&2
    echo "[ERROR] State workspace: $workspace_id" >&2
    echo "[ERROR] Requested workspace: $expected_id" >&2
    return 1
  fi

  log "Planning destruction of $workspace_id. Review Terraform's plan before confirming."
  terraform destroy \
    -target=azapi_resource.workspace \
    -var="subscription_id=$SB_SUB_ID" \
    -var="resource_group_name=$DATABRICKS_RG_NAME" \
    -var="workspace_name=$workspace_name" \
    -var="managed_resource_group_name=$MANAGED_WS_NAME"
}

load_env ".env"

tf_phase="${1:-plan}"

case "$tf_phase" in
  plan|apply)
    if [[ $# -gt 1 ]]; then
      echo "Usage: $0 [plan|apply|destroy <workspace-name>]" >&2
      exit 1
    fi
    ;;
  destroy)
    if [[ $# -ne 2 || -z "$2" ]]; then
      echo "Usage: $0 destroy <workspace-name>" >&2
      exit 1
    fi
    ;;
  *)
    echo "Usage: $0 [plan|apply|destroy <workspace-name>]" >&2
    exit 1
    ;;
esac

terraform init

if [[ "$tf_phase" == "plan" ]]; then
  log "Running terraform plan ..."
  terraform plan \
    -var="subscription_id=$SB_SUB_ID" \
    -var="resource_group_name=$DATABRICKS_RG_NAME" \
    -var="workspace_name=$WS_NAME" \
    -var="managed_resource_group_name=$MANAGED_WS_NAME" \
    -out=workspace.tfplan
elif [[ "$tf_phase" == "apply" ]]; then
  log "Running terraform apply ..."
  # check tfplan file exists
  if [[ ! -f "workspace.tfplan" ]]; then
    log "Terraform plan file 'workspace.tfplan' not found. Please run 'terraform plan' first."
    exit 1
  fi
  terraform apply workspace.tfplan
else
  destroy_workspace "$2"
fi
