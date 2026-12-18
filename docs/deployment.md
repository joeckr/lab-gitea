# Deployment Methods

`lab-gitea` keeps [`deploy/helm/`](../deploy/helm/) as the **single source of truth** for the Gitea + PostgreSQL workload, while organizing target-specific tooling under [`deploy/`](../deploy/) alongside a root [`compose.yml`](../compose.yml) for fast local iteration.

## Architecture

- **Gitea**: Official rootless container image (`dhi.io/gitea:1.27.3-debian13`, UID/GID `1000:1000`) listening on unprivileged HTTP port `3000` (and optional built-in Go SSH server on port `2222`).
- **PostgreSQL**: Docker Hardened Image (DHI) PostgreSQL (`dhi.io/postgres:18.7-debian13`, UID/GID `70:70`, `readOnlyRootFilesystem: true`) deployed via the `oci://ghcr.io/joeckr/charts/postgres` (`0.1.0`) subchart, or an external PostgreSQL instance when `postgres.enabled=false`.
- **Storage**: Longhorn `ReadWriteOnce` PersistentVolumeClaims (`storageClassName: longhorn`, `30Gi` each by default) with `Recreate` deployment strategies to avoid RWO Multi-Attach deadlocks during rollouts.
- **Security**: Compliant with Kubernetes **Pod Security Standards (`restricted`)** — `runAsNonRoot: true`, `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`, `seccompProfile: RuntimeDefault`, `automountServiceAccountToken: false`, and Talos control-plane/master tolerations.
- **Routing**: Kubernetes Gateway API `HTTPRoute` (`gateway.networking.k8s.io/v1`) attached to a Traefik `Gateway` (`traefik-gateway` in namespace `gateway`) behind a Cloudflare Tunnel (`lab-cloudflare-tunnel`), serving `https://gitea.joeckr.dev/` (optional standard `Ingress` fallback disabled by default).
- **Authentication (OIDC)**: Zitadel OpenID Connect (`https://zitadel.joeckr.dev/.well-known/openid-configuration`) auto-configured idempotently on startup via an init container (`environment-to-ini` -> `gitea migrate` -> `gitea admin auth add-oauth` / `update-oauth`).
- **Zero Secrets in Git**: All sensitive values (`db-password`, `secret-key`, `internal-token`, `jwt-secret`, `oidc-client-id`, `oidc-client-secret`) are referenced from a runtime Kubernetes `Secret` (`gitea-secrets`) via `secretKeyRef`.

## Overview

| Method | Path | Target Environment |
|---|---|---|
| **Podman / Docker Compose** | [`compose.yml`](../compose.yml) | Local workstation / container runtime (`http://localhost:3000`) |
| **Helm Chart** | [`deploy/helm/`](../deploy/helm/) | Talos Linux / Kubernetes clusters (and OCI chart source for Quadlet `.kube`) |
| **OpenTofu + Ansible (Proxmox LXC)** | [`deploy/tofu/proxmox/quadlets/`](../deploy/tofu/proxmox/quadlets/) | Self-contained, OCI-publishable Proxmox LXC module with bundled Ansible (`ansible/`) |
| **OpenTofu (Proxmox Native OCI)** | [`deploy/tofu/proxmox/oci/`](../deploy/tofu/proxmox/oci/) | Experimental Proxmox VE 9.1+ native OCI-to-LXC (no Ansible/Podman; single Gitea container image) |

---

## 1. Local Container (`compose.yml`)

Use [`compose.yml`](../compose.yml) for rapid local prototyping of Gitea + PostgreSQL without a cluster or hypervisor:

```sh
# Start Gitea + PostgreSQL in detached mode (http://localhost:3000)
mise run compose

# Follow logs
mise run logs

# Stop and remove containers
mise run down
```

---

## 2. Kubernetes via Helm (`deploy/helm/`)

### 1. Create a `restricted` PSS Namespace

```sh
kubectl create namespace gitea
kubectl label namespace gitea \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/enforce-version=latest \
  pod-security.kubernetes.io/audit=restricted \
  pod-security.kubernetes.io/warn=restricted
```

### 2. Configure Zitadel OIDC Client

In Zitadel (`https://zitadel.joeckr.dev`), create a new **Web** application (OIDC) for Gitea with:
- **Authentication Method**: `Basic` or `Post` (confidential client with Client ID and Client Secret)
- **Redirect URI**: `https://gitea.joeckr.dev/user/oauth2/Zitadel/callback`
  *(If you change `oidc.name` in `deploy/helm/values.yaml`, replace `Zitadel` in the callback path with that name.)*
- **Grant Types**: `Authorization Code`
- **Scopes**: `openid`, `email`, `profile` (plus `groups` if using group mapping)

### 3. Configure Cloudflare Tunnel

Ensure your Cloudflare Tunnel (`lab-cloudflare-tunnel`) routes `gitea.joeckr.dev` to your Traefik Kubernetes Gateway service (`http://traefik.gateway.svc.cluster.local:80` or the LoadBalancer endpoint).

### 4. Create the Install-Time Kubernetes Secret

Run the helper script to generate random cryptographic keys locally and apply `gitea-secrets` directly to the cluster (nothing is written to disk):

```sh
./scripts/create-secrets.sh --namespace gitea
# or: mise run secrets
```

If you want to deploy without OIDC first, pass `--without-oidc`.

### 5. Install or Upgrade the Helm Chart

```sh
helm upgrade --install gitea ./deploy/helm \
  --namespace gitea
```

Optional overrides for OIDC group-based admin mapping, Git-over-SSH, or Traefik Gateway reference:

```sh
helm upgrade --install gitea ./deploy/helm \
  --namespace gitea \
  --set oidc.scopes="openid email profile groups" \
  --set oidc.groupClaimName="groups" \
  --set oidc.adminGroup="gitea-admins" \
  --set gitea.ssh.enabled=true \
  --set gateway.parentRefs[0].name="traefik-gateway" \
  --set gateway.parentRefs[0].namespace="gateway" \
  --set gateway.parentRefs[0].sectionName="web"
```

### Key Configuration Values (`deploy/helm/values.yaml`)

| Parameter | Description | Default |
|---|---|---|
| `secret.create` | Render an in-chart Secret from `secret.data` (for local/Quadlet; keep `false` with ESO) | `false` |
| `secret.existingSecret` | Existing Kubernetes Secret name referenced by pods (defaults to `<gitea.name>-secrets`, i.e. `gitea-secrets`) | `""` |
| `secret.data` | Key/value map rendered into `Secret.stringData` when `secret.create` is `true` and `secret.existingSecret` is empty | `{}` |
| `secretKeys.*` | Key names expected inside the Gitea Secret | `db-password`, `secret-key`, `internal-token`, `jwt-secret`, `oidc-client-id`, `oidc-client-secret` |
| `gitea.image` / `tag` | Gitea rootless container image | `dhi.io/gitea:1.27.3-debian13` |
| `gitea.domain` | Public domain name | `gitea.joeckr.dev` |
| `gitea.rootUrl` | External base URL | `https://gitea.joeckr.dev/` |
| `gitea.httpPort` | Unprivileged HTTP listen port | `3000` |
| `gitea.storage.storageClass` | PVC StorageClass for Gitea data & config | `longhorn` |
| `gitea.storage.size` | PVC size for Gitea | `30Gi` |
| `gitea.ssh.enabled` | Enable built-in Go SSH server (port `2222`) & SSH Service | `false` |
| `oidc.enabled` | Auto-reconcile OIDC auth source on startup | `true` |
| `oidc.name` | Display name of the OIDC login button | `Zitadel` |
| `oidc.autoDiscoverUrl` | OIDC `.well-known/openid-configuration` URL | `https://zitadel.joeckr.dev/.well-known/openid-configuration` |
| `oidc.scopes` | Space-separated OIDC scopes | `openid email profile` |
| `oidc.groupClaimName` | Optional OIDC claim for group mapping | `""` |
| `oidc.adminGroup` | Optional OIDC group granted Gitea admin | `""` |
| `postgres.enabled` | Deploy the `oci://ghcr.io/joeckr/charts/postgres` subchart alongside Gitea | `true` |
| `postgres.workloadType` | Workload controller for PostgreSQL (`StatefulSet` for K8s, `Deployment` for Quadlet) | `StatefulSet` |
| `postgres.image.repository` / `tag` | DHI PostgreSQL image | `dhi.io/postgres:18.7-debian13` |
| `postgres.persistence.storageClass` | PVC StorageClass for PostgreSQL | `longhorn` |
| `postgres.persistence.size` | PVC size for PostgreSQL | `30Gi` |
| `externalPostgres.*` | External PostgreSQL host/port/db/user/sslMode when `postgres.enabled=false` | `sslMode: require` |
| `gateway.enabled` | Create Gateway API `HTTPRoute` | `true` |
| `gateway.parentRefs` | Target Traefik `Gateway` reference(s) | `gateway/traefik-gateway` (`web`) |
| `gateway.hostnames` | Hostnames matched by the `HTTPRoute` | `["gitea.joeckr.dev"]` |
| `ingress.enabled` | Fallback `networking.k8s.io/v1` Ingress | `false` |

For full cluster validation steps, see [Testing & Validation](testing.md).

---

## 3. Proxmox VE LXC via OpenTofu + Ansible + Quadlet `.kube`

> [!WARNING]
> **Proxmox LXC & OCI Deployments May Be Untested:**
> - **Proxmox LXC (`deploy/tofu/proxmox/quadlets/`)** renders `deploy/helm/` into a Podman Quadlet `.kube` unit inside an LXC. If changes are made to the Helm chart or if the chart is not designed specifically for Podman Quadlets, it may not work out of the box and may require some tweaking or corrections.
> - **Proxmox Native OCI (`deploy/tofu/proxmox/oci/`)** relies on native OCI-to-LXC support newly released in Proxmox VE 9.1+. It is experimental, may be untested, and is not guaranteed to work — it is included for experimentation.

Rather than maintaining a duplicate container definition, [`deploy/tofu/proxmox/quadlets/ansible/playbook.yml`](../deploy/tofu/proxmox/quadlets/ansible/playbook.yml) is bundled inside the OpenTofu module so the module can be published as a self-contained OCI artifact to GHCR (`oci://ghcr.io/joeckr/tofu/proxmox/quadlets/lab-gitea`). It renders `helm_chart_ref` (either `oci://ghcr.io/joeckr/charts/lab-gitea` or `../../../helm` locally) on the control node (with `ingress.enabled=false` and `gateway.enabled=false`) and deploys it as a native **Podman Quadlet `.kube` unit** (`/etc/containers/systemd/gitea.kube` + `0600` `/etc/containers/systemd/gitea.yaml`) publishing HTTP (`3000:3000`) and SSH (`2222:2222`) by default.

[`deploy/tofu/proxmox/quadlets/`](../deploy/tofu/proxmox/quadlets/) provisions the unprivileged Proxmox LXC (`2` vCPU, `2048 MiB` RAM, `1024 MiB` swap, `20 GiB` disk by default) and invokes the Ansible playbook automatically via the `ansible/ansible` provider:

```sh
# 1. Copy example variables and customize
cp deploy/tofu/proxmox/quadlets/terraform.tfvars.example deploy/tofu/proxmox/quadlets/terraform.tfvars

# 2. Export Proxmox API credentials
export PROXMOX_VE_API_TOKEN="user@pam!token-id=token-secret"

# 3. Initialize, validate, plan, and apply (provisions LXC + runs Ansible)
mise run tofu-init
mise run tofu-validate
mise run tofu-plan
mise run tofu-apply

# 4. Tear down when done
mise run tofu-destroy
```

You can also run the bundled Ansible playbook standalone against any existing Linux host or LXC:

```sh
cp deploy/tofu/proxmox/quadlets/ansible/inventory.example.yml deploy/tofu/proxmox/quadlets/ansible/inventory.yml
mise run ansible-check
mise run ansible-deploy
```

For experimental single-container deployment directly on **Proxmox VE 9.1+** without Ansible or Podman, see [`deploy/tofu/proxmox/oci/`](../deploy/tofu/proxmox/oci/) (`mise run tofu-test proxmox/oci`, published to `oci://ghcr.io/joeckr/tofu/proxmox/oci/lab-gitea`).

See [`docs/gitops.md`](gitops.md) for running both Helm and OpenTofu/Ansible under Flux CD with External Secrets Operator.
