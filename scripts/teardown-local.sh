#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="prod-lab"

if ! command -v k3d >/dev/null 2>&1; then
  echo "Error: 'k3d' is not installed or not in PATH." >&2
  exit 1
fi

if k3d cluster list -o json | grep -q "\"name\":\"${CLUSTER_NAME}\""; then
  echo "==> Deleting k3d cluster '${CLUSTER_NAME}'..."
  k3d cluster delete "${CLUSTER_NAME}"
  echo "==> Cluster '${CLUSTER_NAME}' deleted."
else
  echo "Cluster '${CLUSTER_NAME}' does not exist. Nothing to tear down."
fi
