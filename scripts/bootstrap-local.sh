#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
K3D_CONFIG="${REPO_ROOT}/infra/local-k3d/k3d-config.yaml"
CLUSTER_NAME="prod-lab"
ARGOCD_NAMESPACE="argocd"
ARGOCD_MANIFEST_URL="https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml"

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Error: required command '$1' is not installed or not in PATH." >&2
    exit 1
  fi
}

require_cmd docker
require_cmd k3d
require_cmd kubectl

if ! docker info >/dev/null 2>&1; then
  echo "Error: Docker daemon is not running. Start Docker Desktop / Docker engine and retry." >&2
  exit 1
fi

echo "==> Checking for existing k3d cluster '${CLUSTER_NAME}'..."
if k3d cluster list -o json | grep -q "\"name\":\"${CLUSTER_NAME}\""; then
  echo "Cluster '${CLUSTER_NAME}' already exists. Ensuring kubeconfig is merged..."
  k3d kubeconfig merge "${CLUSTER_NAME}" --kubeconfig-switch-context
else
  echo "==> Creating k3d cluster '${CLUSTER_NAME}' from ${K3D_CONFIG}..."
  k3d cluster create --config "${K3D_CONFIG}"
fi

echo "==> Waiting for all Kubernetes nodes to become Ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=180s

echo "==> Ensuring namespace '${ARGOCD_NAMESPACE}' exists..."
kubectl create namespace "${ARGOCD_NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

echo "==> Installing Argo CD into namespace '${ARGOCD_NAMESPACE}'..."
kubectl apply --server-side --force-conflicts -n "${ARGOCD_NAMESPACE}" -f "${ARGOCD_MANIFEST_URL}"

echo "==> Waiting for Argo CD deployments to become Available..."
kubectl wait --for=condition=Available deployment --all -n "${ARGOCD_NAMESPACE}" --timeout=300s

echo "==> Waiting for all Argo CD pods to become Ready..."
kubectl wait --for=condition=Ready pods --all -n "${ARGOCD_NAMESPACE}" --timeout=300s

echo ""
echo "============================================================"
echo "Argo CD is ready in cluster '${CLUSTER_NAME}'!"
echo "============================================================"
echo -n "Initial admin password: "
kubectl -n "${ARGOCD_NAMESPACE}" get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
echo ""
echo ""
echo "Port-forward the Argo CD UI/API to https://localhost:8081 with:"
echo "  kubectl port-forward svc/argocd-server -n ${ARGOCD_NAMESPACE} 8081:443"
echo ""
echo "Username: admin"
echo "============================================================"
