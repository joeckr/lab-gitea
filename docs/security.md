# Security & Hardened Architecture

`lab-gitea` is architected to deploy rootless, hardened Gitea and PostgreSQL workloads out of the box without requiring host root privileges, compliant with the Kubernetes **Pod Security Admission (PSA)** `restricted` profile on Talos Linux and unprivileged Proxmox VE LXC defaults.

---

## Hardened Container Standards (Kubernetes PSS `restricted`)

Under the Kubernetes **Pod Security Admission (PSA)** `restricted` profile and modern hardened container runtimes:

- **Must Run As Non-Root**: Both Deployments set `securityContext.runAsNonRoot: true` — Gitea runs as UID/GID `1000:1000` (`-rootless` image) and [`joeckr/oci-postgres`](https://github.com/joeckr/oci-postgres) runs with an arbitrary non-root UID and group 0 (`PGDATA=/tmp/data`).
- **Drop All Capabilities**: Every init container (`wait-for-postgres`, `configure-gitea`) and application container (`gitea`, `postgres`) explicitly drops all Linux capabilities (`capabilities.drop: ["ALL"]`).
- **Disallow Privilege Escalation**: All containers enforce `allowPrivilegeEscalation: false`.
- **RuntimeDefault Seccomp**: Both Deployments enforce `seccompProfile: { type: RuntimeDefault }`.
- **Credential Protection**: Both Deployments set `automountServiceAccountToken: false` and inject secrets strictly via `secretKeyRef` from an install-time or ESO-managed Kubernetes `Secret` (`gitea-secrets`).
- **Storage Permissions**: Longhorn `ReadWriteOnce` PVCs use `fsGroup` (`1000` for Gitea, `1031` for PostgreSQL) with `fsGroupChangePolicy: OnRootMismatch` and `strategy.type: Recreate` to prevent RWO Multi-Attach deadlocks.
- **Unprivileged Ports**: Gitea HTTP listens on `3000`, optional built-in Go SSH listens on `2222`, and PostgreSQL listens on `5432`.
- **Root Filesystem Exception (`KSV-0014`)**: Gitea rootless containers and `joeckr/oci-postgres` require writable runtime paths (e.g. `/tmp`) alongside mounted data/config volumes. This exception is explicitly scoped in [`.trivyignore.yaml`](../.trivyignore.yaml) to `templates/deployment.yaml` and `templates/postgres-deployment.yaml`.

### PSS `restricted` Compliance Matrix

| Security Dimension | `restricted` PSS Requirement | Implementation in `lab-gitea` |
|---|---|---|
| **Workload Execution** | `runAsNonRoot: true` | Gitea (`1000:1000` rootless), `joeckr/oci-postgres` (arbitrary non-root UID, GID 0) |
| **Capabilities** | `capabilities.drop: ["ALL"]` | Applied to all init and application containers in `deploy/helm/` |
| **Privilege Escalation** | `allowPrivilegeEscalation: false` | Applied to all init and application containers |
| **Seccomp Profile** | `RuntimeDefault` | Set in `podSecurityContext` on both Deployments |
| **Service Account Token** | Disabled unless needed | `automountServiceAccountToken: false` on both Deployments |
| **Storage Permissions** | Non-root writable PVCs | `fsGroup` + `fsGroupChangePolicy: OnRootMismatch` on Longhorn PVCs |
| **Ports** | Unprivileged (> 1024) | Gitea HTTP `3000`, SSH `2222`, PostgreSQL `5432` |
| **Ingress / Routing Layer** | Standard Gateway API / Ingress | Gateway API `HTTPRoute` (`gateway.networking.k8s.io/v1`) or optional `Ingress` |

---

## Proxmox LXC Security Defaults

The OpenTofu configurations in [`deploy/tofu/proxmox/lxc/`](../deploy/tofu/proxmox/lxc/) and [`deploy/tofu/proxmox/oci/`](../deploy/tofu/proxmox/oci/) follow least-privilege defaults:

- **Unprivileged Containers**: `unprivileged = true` by default so container UIDs are mapped to unprivileged host UIDs.
- **No Committed Credentials**: Authentication uses `PROXMOX_VE_API_TOKEN` or Flux `varsFrom` secrets rather than storing secrets in `*.tfvars` files (which are gitignored).
- **Protected Quadlet Manifests**: Ansible writes the rendered Kubernetes manifest containing secrets to `/etc/containers/systemd/gitea.yaml` with `0600` root-only permissions and `no_log: true`, and removes temporary secret values files in an `always:` block.

---

## Local Environment & Podman Setup

To ensure containerized applications and Helm charts tested locally run cleanly when deployed to hardened Kubernetes environments, this repository is designed to be used alongside the Podman configuration in [joeckr/dotfiles](https://github.com/joeckr/dotfiles).

The dotfiles repository provides a centralized [`containers.conf`](https://github.com/joeckr/dotfiles/blob/main/containers/containers.conf) (deployed to `~/.config/containers/containers.conf`) that configures Podman to enforce rootless and hardened container runtime restrictions in testing:

| Security Rule | Podman Configuration | Description |
|---|---|---|
| **Random UID (`MustRunAsRange`)** | `userns = "auto"` | Allocates dynamic subordinate UID/GID ranges from `/etc/subuid` and `/etc/subgid`. Containers run unprivileged without mapping host root. |
| **Drop Capabilities** | `default_capabilities = ["NET_BIND_SERVICE"]` | Drops standard root capabilities and permits only `NET_BIND_SERVICE`. |
| **Disallow Privileged** | `privileged = false` | Disallows privileged container execution by default. |
| **Seccomp Profile** | `seccomp_profile = "/usr/share/containers/seccomp.json"` | Enforces the runtime default seccomp profile (`RuntimeDefault`). |
| **Namespace Isolation** | `cgroupns`, `ipcns`, `pidns`, `utsns = "private"` | Enforces private container namespaces. |
