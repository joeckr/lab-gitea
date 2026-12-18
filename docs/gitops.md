# GitOps with Flux CD, `tofu-controller`, and External Secrets

`lab-gitea` is designed so **Flux CD** acts as the single GitOps operator for both deployment targets:

- **Kubernetes (`deploy/helm/`)** — Reconciled via Flux `HelmRelease` from `oci://ghcr.io/joeckr/charts/lab-gitea`.
- **Proxmox VE LXC (`deploy/tofu/proxmox/quadlets/` with bundled `ansible/` rendering `helm_chart_ref` to a Quadlet `.kube` unit)** — Published as an OCI module artifact to GHCR (`oci://ghcr.io/joeckr/tofu/proxmox/quadlets/lab-gitea`) and reconciled via Flux [`tofu-controller`](https://github.com/flux-iac/tofu-controller) using an Ansible + Helm `tf-runner` image. (An experimental Proxmox VE 9.1+ native OCI target is also available at `deploy/tofu/proxmox/oci/` / `oci://ghcr.io/joeckr/tofu/proxmox/oci/lab-gitea`.)
- **Secrets (Both Targets)** — Synced from your secret store into Kubernetes `Secret` objects by **External Secrets Operator (ESO)** and injected into Helm and OpenTofu/Ansible without committing credentials to Git.

```text
Git Repo (main) — Single Source of Truth: deploy/helm/
  ├── deploy/helm/       ──> Flux HelmRelease ──> K8s Pods (mounts ESO Secret `gitea-secrets`)
  └── deploy/tofu/       ──> Flux tofu-controller (Ansible + Helm runner)
        ├── bpg/proxmox  ──> Provisions/updates Proxmox LXC (`gitea`)
        └── ansible      ──> Renders deploy/helm/ (0600 YAML w/ secrets) + .kube Quadlet + restarts systemd
                               ▲
External Secret Store ──> ESO ─┴─> K8s Secrets (Proxmox token, SSH key, app_secrets)
```

---

## 1. Syncing Secrets with External Secrets Operator (ESO)

Create `ExternalSecret` resources in your Flux cluster repo to materialize Kubernetes `Secret` objects:

1. **Proxmox API token** (`proxmox-credentials`) — contains key `proxmox_api_token` (or `PROXMOX_VE_API_TOKEN`).
2. **SSH private key** (`gitea-ssh-key`) — contains key `id_ed25519` (mounted as a file into the `tofu-controller` runner pod).
3. **Application secrets** (`gitea-secrets` / `gitea-tofu-secrets`) — contains keys matching `deploy/helm/values.yaml` `secretKeys`:
   - `db-password`, `secret-key`, `internal-token`, `jwt-secret`, `oidc-client-id`, `oidc-client-secret`.
   - Used directly by Helm on Kubernetes via `secret.existingSecret: gitea-secrets` (`secret.create: false`).
   - Passed to OpenTofu as a JSON-encoded map in key `app_secrets` so Ansible renders them into the Helm `Secret` (`secret.create: true`, `secret.data: ...`) inside `/etc/containers/systemd/gitea.yaml` (`0600`, `no_log: true`) consumed by Podman Quadlet `.kube`.

Example `ExternalSecret` for `app_secrets` (JSON map for `tofu-controller` `varsFrom`):

```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: gitea-tofu-secrets
  namespace: flux-system
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: cluster-secret-store
    kind: ClusterSecretStore
  target:
    name: gitea-tofu-secrets
    template:
      data:
        # Maps directly to OpenTofu `variable "app_secrets"` (map(string)) via varsFrom
        app_secrets: |
          {{ dict
            "db-password" .db_password
            "secret-key" .secret_key
            "internal-token" .internal_token
            "jwt-secret" .jwt_secret
            "oidc-client-id" .oidc_client_id
            "oidc-client-secret" .oidc_client_secret
            | toJson }}
  data:
    - secretKey: db_password
      remoteRef:
        key: gitea/config
        property: db_password
    - secretKey: secret_key
      remoteRef:
        key: gitea/config
        property: secret_key
    - secretKey: internal_token
      remoteRef:
        key: gitea/config
        property: internal_token
    - secretKey: jwt_secret
      remoteRef:
        key: gitea/config
        property: jwt_secret
    - secretKey: oidc_client_id
      remoteRef:
        key: gitea/config
        property: oidc_client_id
    - secretKey: oidc_client_secret
      remoteRef:
        key: gitea/config
        property: oidc_client_secret
```

---

## 2. Reconciling Proxmox LXC + Quadlet via Flux `tofu-controller`

Point a Flux `Terraform` custom resource at `./deploy/tofu/proxmox/quadlets` using an Ansible-enabled `tf-runner` image:

```yaml
apiVersion: infra.contrib.fluxcd.io/v1alpha2
kind: Terraform
metadata:
  name: gitea-quadlets
  namespace: flux-system
spec:
  interval: 15m
  approvePlan: auto
  path: ./deploy/tofu/proxmox/quadlets
  sourceRef:
    kind: GitRepository
    name: lab-gitea
    namespace: flux-system

  # Use an Ansible-enabled tf-runner image and mount the ESO-managed SSH private key
  runnerPodTemplate:
    spec:
      image: ghcr.io/<your-org>/tf-runner-ansible:<tag>
      volumes:
        - name: ssh-key
          secret:
            secretName: gitea-ssh-key
            defaultMode: 0400
      volumeMounts:
        - name: ssh-key
          mountPath: /etc/ssh-key
          readOnly: true

  # Non-sensitive configuration
  vars:
    - name: proxmox_endpoint
      value: "https://pve.example.com:8006/"
    - name: node_name
      value: "pve"
    - name: hostname
      value: "gitea"
    - name: template_file_id
      value: "local:vztmpl/debian-13-standard_13.1-2_amd64.tar.zst"
    - name: ipv4_address
      value: "192.168.1.50/24"
    - name: ipv4_gateway
      value: "192.168.1.1"
    - name: ssh_public_keys
      value:
        - "ssh-ed25519 AAAA... flux-tofu-runner"
    - name: enable_ansible
      value: true
    - name: helm_chart_ref
      value: "oci://ghcr.io/joeckr/charts/lab-gitea"
    - name: helm_chart_version
      value: "0.1.0"
    - name: publish_ports
      value:
        - "3000:3000"
        - "2222:2222"
    - name: ansible_ssh_private_key_file
      value: "/etc/ssh-key/id_ed25519"

  # Sensitive inputs injected from ESO-managed Kubernetes Secrets
  varsFrom:
    - kind: Secret
      name: proxmox-credentials  # supplies `proxmox_api_token`
    - kind: Secret
      name: gitea-tofu-secrets   # supplies `app_secrets`
```

### How Updates Flow Automatically

1. **Chart version or bundled playbook change**:
   - `main.tf` computes `deploy_config_hash` over `ansible/playbook.yml`, `hostname`, `helm_chart_ref`, `helm_chart_version`, and `publish_ports` and passes it to `ansible_playbook`.
   - When you bump `helm_chart_version` (or update the bundled playbook), Flux `tofu-controller` detects the hash change, runs `ansible-playbook`, re-renders the Helm chart into `/etc/containers/systemd/gitea.yaml`, updates `gitea.kube`, and reloads/restarts `gitea`.
2. **Secret rotation in ESO**:
   - ESO updates the Kubernetes `Secret` → `varsFrom` passes the updated `app_secrets` map → OpenTofu re-runs `ansible_playbook` → Ansible re-renders `/etc/containers/systemd/gitea.yaml` (`0600`, `no_log: true`) with the rotated Helm `Secret` and restarts `gitea`.
3. **Container image updates**:
   - Handled automatically on the LXC by `podman-auto-update.timer` (enabled by Ansible) with automatic rollback if the healthcheck fails.

---

## 3. Reconciling Kubernetes via Flux `HelmRelease`

For Kubernetes clusters, point a Flux `HelmRelease` at the published OCI chart from GHCR (built from `deploy/helm/`) and reference the ESO-managed `Secret` via `secret.existingSecret`:

```yaml
apiVersion: helm.toolkit.fluxcd.io/v2
kind: HelmRelease
metadata:
  name: gitea
  namespace: gitea
spec:
  interval: 15m
  chartRef:
    kind: OCIRepository
    name: lab-gitea
    namespace: flux-system
  values:
    secret:
      create: false
      existingSecret: gitea-secrets
```
