# Testing & Validation Process

`lab-gitea` follows a 3-tier testing workflow for container and Kubernetes workloads, alongside validation tasks for OpenTofu and Ansible deployments.

```text
┌─────────────────────────┐     ┌─────────────────────────┐     ┌─────────────────────────┐
│ Tier 1: Local Container │ ──> │ Tier 2: Podman Play     │ ──> │ Tier 3: K8s Cluster     │
│ Fast local prototyping  │     │ Validate K8s manifests  │     │ Live Helm verification  │
│ (compose.yml)           │     │ (podman play kube)      │     │ (helm upgrade --install)│
└─────────────────────────┘     └─────────────────────────┘     └─────────────────────────┘
```

---

## Tier 1: Local Container Validation (`compose.yml`)

The [`compose.yml`](../compose.yml) stack runs Gitea (`1.27.3-debian13`) alongside `dhi.io/postgres:18.7-debian13` locally using Podman Compose:

```sh
# Start Gitea + PostgreSQL in detached mode
mise run compose

# Follow logs
mise run logs

# Verify health endpoint
curl -fsS http://localhost:3000/api/healthz

# Stop stack
mise run down
```

---

## Tier 2: Local Kubernetes Manifest Testing (`mise run play`)

Lint and render the Helm manifests, then test them locally with Podman Play Kube:

```sh
# Run all linters, secret scans, and Trivy IaC checks
mise run check

# Lint and render Helm templates to rendered.yaml
mise run helm-l
mise run helm-t

# Play rendered manifests locally
mise run play

# Teardown played pods
mise run play-d
```

---

## Tier 3: Cluster Deployment & Verification on Talos Linux Kubernetes

### 1. Verify Cluster & Namespace PSS Labels

```sh
kubectl config current-context
kubectl get ns gitea --show-labels
# Expected:
# pod-security.kubernetes.io/enforce=restricted
# pod-security.kubernetes.io/enforce-version=latest
```

### 2. Deploy Secrets & Helm Release

```sh
./scripts/create-secrets.sh --namespace gitea
helm upgrade --install gitea ./deploy/helm --namespace gitea
```

### 3. Verify Deployment, PSS Compliance, HTTPRoute & Zitadel OIDC

```sh
# Confirm Longhorn PVCs are Bound and pods are Running (no PSA rejections)
kubectl -n gitea get pvc,pods

# Check init container logs (DB wait, migrations, Zitadel OIDC reconciliation)
kubectl -n gitea logs deploy/gitea -c configure-gitea

# Check Gateway API HTTPRoute acceptance
kubectl -n gitea get httproute gitea-httproute -o yaml

# Confirm Zitadel OIDC auth source is registered in Gitea
kubectl -n gitea exec deploy/gitea -- \
  gitea --config /etc/gitea/app.ini admin auth list
```

### 4. Uninstall from the Cluster

```sh
helm uninstall gitea --namespace gitea
```

---

## OpenTofu & Ansible Validation (`deploy/tofu/proxmox/quadlets/` & `proxmox/oci/`)

Before applying infrastructure changes to Proxmox VE, validate formatting, syntax, linting, documentation, and execution plans:

```sh
mise run tofu-fmt
mise run tofu-init
mise run tofu-validate
mise run tofu-docs
mise run trivy-config
mise run tofu-plan
```
