# Local Kubernetes + GitOps Lab (`prod-lab`)

A clean, reusable local Kubernetes (k3s via `k3d`) and GitOps (Argo CD) lab designed to mirror production topology before migrating to Oracle Cloud Always Free k3s.

## Architecture Overview

- **Cluster (`prod-lab`)**: 3-node k3s cluster running in Docker via `k3d` (`1` server/control-plane node + `2` agent/worker nodes), defined declaratively in `infra/local-k3d/k3d-config.yaml`.
- **Ingress & Load Balancing**: `k3d`'s built-in `serverlb` proxy forwards host ports `8080` and `8443` to ports `80` and `443` on the cluster's Traefik Ingress Controller.
- **GitOps Control Plane**: Argo CD installed in the `argocd` namespace, continuously reconciling Kubernetes manifests from Git.

```text
Host (localhost:8080 / 8443)
  └── k3d serverlb (Docker proxy)
        └── k3s Traefik Ingress (80 / 443)
              └── Workloads on prod-lab (1 server + 2 agents)

Host (localhost:8081 via kubectl port-forward)
  └── argocd-server (argocd namespace)
```

## Prerequisites

- `docker` (Docker Desktop or Docker Engine, running)
- `kubectl`
- `helm`
- `k3d`

## Quick Start

1. **Bootstrap the cluster and Argo CD** (from Git Bash, WSL, macOS, or Linux):
   ```bash
   bash scripts/bootstrap-local.sh
   ```
2. **Access the Argo CD UI**:
   Run the `kubectl port-forward` command printed by the script:
   ```bash
   kubectl port-forward svc/argocd-server -n argocd 8081:443
   ```
   Open `https://localhost:8081`, accept the self-signed certificate warning, and log in with username `admin` and the printed initial password.

## Daily Lifecycle (Start / Stop / Teardown)

Pause the cluster when not in use (preserves cluster state and installed workloads):
```bash
k3d cluster stop prod-lab
```

Resume the cluster later:
```bash
k3d cluster start prod-lab
```

Completely delete the cluster:
```bash
bash scripts/teardown-local.sh
```
