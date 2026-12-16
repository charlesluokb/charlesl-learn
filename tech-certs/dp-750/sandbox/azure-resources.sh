#!/usr/bin/env bash

show_container_blobs() {
  local sa_name="$1"
  local container_name="$2"

  az storage blob list \
    --account-name "$sa_name" \
    --container-name "$container_name" \
    --auth-mode login \
    --output table
}

show_container_blobs "dbstorage3t7evfhuflok2" "unity-catalog-storage"