#!/usr/bin/env bash
set -euo pipefail

# Prevent Git Bash on Windows from rewriting Linux container paths
export MSYS_NO_PATHCONV=1

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DOCKER_ROOT="${REPO_ROOT}"

# Convert MSYS path (/c/Users/...) to Windows path if cygpath is available
if command -v cygpath >/dev/null 2>&1; then
  DOCKER_ROOT="$(cygpath -m "${REPO_ROOT}")"
fi

echo "==> [1/3] Running Gitleaks secrets scan..."
docker run --rm -v "${DOCKER_ROOT}:/repo" \
  ghcr.io/gitleaks/gitleaks:latest detect \
  --source=/repo --verbose --redact

echo ""
echo "==> [2/3] Running Checkov IaC scan on k8s/ (and terraform/ if present)..."
CHECKOV_ARGS=(-d /tf/k8s --framework kubernetes --compact --quiet)
if [ -d "${REPO_ROOT}/terraform" ]; then
  CHECKOV_ARGS+=(-d /tf/terraform --framework terraform)
fi
docker run --rm -v "${DOCKER_ROOT}:/tf" \
  ghcr.io/bridgecrewio/checkov:latest "${CHECKOV_ARGS[@]}"

echo ""
echo "==> [3/3] Building demo-api:local-sec and scanning with Trivy (CRITICAL, HIGH)..."
docker build -t demo-api:local-sec "${DOCKER_ROOT}/apps/demo-api"

TMP_TAR="$(mktemp /tmp/demo-api-sec-XXXXXX.tar)"
trap 'rm -f "${TMP_TAR}"' EXIT
TMP_TAR_DOCKER="${TMP_TAR}"
if command -v cygpath >/dev/null 2>&1; then
  TMP_TAR_DOCKER="$(cygpath -m "${TMP_TAR}")"
fi
docker save demo-api:local-sec -o "${TMP_TAR_DOCKER}"

docker run --rm -v "${TMP_TAR_DOCKER}:/image.tar:ro" \
  aquasec/trivy:latest image \
  --input /image.tar \
  --severity CRITICAL,HIGH \
  --ignore-unfixed \
  --exit-code 1

echo ""
echo "All local DevSecOps checks passed!"
