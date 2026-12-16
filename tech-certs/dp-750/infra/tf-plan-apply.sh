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

load_env ".env"

tf_phase="${1:-plan}"

# initialize terraform
terraform init

# RUN terraform plan if tf_phase set to 'plan', otherwise run terraform apply"

if [[ "$tf_phase" == "plan" ]]; then
  log "Running terraform plan ..."
  terraform plan \
    -var="subscription_id=$SB_SUB_ID" \
    -var="resource_group_name=$DATABRICKS_RG_NAME" \
    -var="workspace_name=$WS_NAME" \
    -var="managed_resource_group_name=$MANAGED_WS_NAME" \
    -out=workspace.tfplan
else
  log "Running terraform apply ..."
  # check tfplan file exists
  if [[ ! -f "workspace.tfplan" ]]; then
    log "Terraform plan file 'workspace.tfplan' not found. Please run 'terraform plan' first."
    exit 1
  fi
  terraform apply workspace.tfplan
fi


