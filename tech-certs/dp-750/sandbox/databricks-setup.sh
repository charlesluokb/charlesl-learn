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

login() {
  log "Logging into Azure CLI ..."
  local cert_path="$HOME/dev/certs/cacert.pem"
  if [[ ! -f "$cert_path" ]]; then
    log "Certificate file $cert_path not found."
  fi
    REQUESTS_CA_BUNDLE="$cert_path"

  az login --tenant "$SB_TENANT_ID" --allow-no-subscriptions
}

log() {
  local message="$1"
  echo "[INFO] $message"
}

install_databricks_cli() {
  if ! command -v databricks &> /dev/null; then
    log "Databricks CLI not found. Installing ..."
    brew tap databricks/tap
    brew trust databricks/tap
    brew install --appdir="$HOME/Applications" databricks
  else
    log "Databricks CLI is already installed."
  fi
}

list_active_databricks() {
  log "Listing active Databricks ..."
  # only show the following columns in the output: ComputeMode, location, resourceGroup, managedResourceGroupId, WorkspaceUrl
  az databricks workspace list \
   --resource-group "$DATABRICKS_RG_NAME" \
   --query "[].{Name:name, ComputeMode:sku.tier, location:location, resourceGroup:resourceGroup, managedResourceGroupId:managedResourceGroupId, WorkspaceUrl:workspaceUrl}" \
   --output table
}

#install_databricks_cli

load_env "./.env"
login
list_active_databricks
