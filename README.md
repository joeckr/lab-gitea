# lab-gitea

Source-of-truth Helm chart and multi-target deployment configuration for running **Gitea** (with hardened rootless PostgreSQL and Zitadel OIDC) across local container runtimes, hardened Kubernetes on **Talos Linux**, and **Proxmox VE LXC**.

---

## Features

- **Multi-Target Deployments (`deploy/`)**:
  - **Helm Chart (`deploy/helm/`)**: Single source of truth for Gitea + `oci://ghcr.io/joeckr/charts/postgres` (DHI PostgreSQL `dhi.io/postgres:18.7-debian13`) — deploys directly to Kubernetes with PSS `restricted` defaults, Longhorn `ReadWriteOnce` storage, Gateway API `HTTPRoute` (Traefik + Cloudflare Tunnel), and idempotent Zitadel OIDC startup reconciliation; also renders into a Podman Quadlet `.kube` manifest for LXC/VM hosts.
  - **OpenTofu (`deploy/tofu/{env}/{target}/`)**: Self-contained, OCI-publishable modules for Proxmox VE:
    - `deploy/tofu/proxmox/quadlets/` — Unprivileged Proxmox VE LXC (`bpg/proxmox` + bundled Ansible rendering `helm_chart_ref` into a Podman Quadlet `.kube` unit publishing HTTP `3000` and SSH `2222`).
    - `deploy/tofu/proxmox/oci/` — Experimental Proxmox VE 9.1+ native OCI-to-LXC (`proxmox_oci_image`, no Ansible/Podman; single Gitea container image).
    - *Note: Proxmox LXC and OCI deployments may be untested. LXC renders `deploy/helm/` into Podman Quadlets and may require tweaking if chart changes are not Quadlet-compatible; Proxmox VE 9.1+ native OCI-to-LXC is experimental and not guaranteed to work.*
- **Local Compose (`compose.yml`)**:
  - Spin up and test Gitea (`dhi.io/gitea:1.27.3-debian13`) + PostgreSQL (`dhi.io/postgres:18.7-debian13`) locally on `http://localhost:3000`.
- **Zero Secrets in Git**:
  - All sensitive values (`db-password`, `secret-key`, `internal-token`, `jwt-secret`, `oidc-client-id`, `oidc-client-secret`) are injected at runtime via `secret.existingSecret` (defaults to `gitea-secrets`, generated via [`scripts/create-secrets.sh`](scripts/create-secrets.sh) or External Secrets Operator) or OpenTofu `app_secrets`.
- **Structured Documentation (`docs/`)**:
  - Dedicated guides for deployment methods, GitOps (Flux CD + `tofu-controller` + ESO), security standards, and testing workflows.
- **Environment & Tooling (`mise` & `hk`)**:
  - `mise.toml`: Tool version management (`helm`, `opentofu`, `tflint`, `terraform-docs`, `ansible-lint`, `betterleaks`, `addlicense`, `trivy`, `actionlint`, `shellcheck`, `zizmor`, `hk`, `pkl`, `tombi`, `yamllint`) and task aliases.
  - `hk.pkl`: Git hooks and checks enforcing Conventional Commits, branch protection, secret scanning (`betterleaks`), Helm linting, OpenTofu formatting/linting/docs, Ansible linting, Trivy IaC scanning, workflow linting, and security audits.
- **GitHub Actions CI (`.github/workflows/`)**:
  - Reusable workflows powered by [`joeckr/ci-templates`](https://github.com/joeckr/ci-templates) (`v1.26.0`): `lint.yml`, `security.yml`, `release.yml`, and `test_release.yml`.

---

## Documentation

Extended guides live under [`docs/`](docs/README.md):

- [Deployment Methods](docs/deployment.md) — Local Compose, Talos Kubernetes via Helm (Longhorn, Traefik Gateway API, Cloudflare Tunnel, Zitadel OIDC, optional SSH, `values.yaml` reference), and Proxmox VE LXC via OpenTofu + Ansible (Helm → Quadlet `.kube`).
- [GitOps (Flux CD & External Secrets)](docs/gitops.md) — Reconciling Helm and Proxmox LXC (`tofu-controller` + Ansible runner) with Flux CD and ESO secret injection for `gitea-secrets`.
- [Security & Hardened Architecture](docs/security.md) — Kubernetes PSS `restricted` compliance matrix for Gitea & PostgreSQL, Proxmox LXC defaults, and hardened Podman setup.
- [Testing & Validation](docs/testing.md) — 3-tier container/Kubernetes validation workflow, Zitadel OIDC & HTTPRoute verification, and OpenTofu validation.

---

## Directory Structure

```text
.
├── .github/
│   ├── dependabot.yml
│   └── workflows/
│       ├── lint.yml                 # Lints workflows, Ansible, commits, OpenTofu, and shell scripts
│       ├── security.yml             # Secret scanning (betterleaks), Trivy config, and zizmor audits
│       ├── release.yml              # Semantic release, Helm chart & OpenTofu OCI publishing to GHCR
│       └── test_release.yml         # PR dry-run test for releases, Helm, and OpenTofu packaging
├── deploy/
│   ├── helm/
│   │   ├── Chart.yaml               # Helm chart metadata (single source of truth)
│   │   ├── values.yaml              # Non-secret Gitea, PostgreSQL, Zitadel OIDC, and Gateway defaults
│   │   ├── .helmignore
│   │   └── templates/               # Deployments, Services, PVCs, ConfigMap, HTTPRoute, Ingress, Secret
│   └── tofu/
│       └── proxmox/
│           ├── quadlets/                 # Self-contained OCI-publishable Proxmox LXC module + bundled Ansible
│           │   └── ansible/         # Renders Helm chart to a Podman Quadlet .kube unit
│           └── oci/                 # Experimental Proxmox VE 9.1+ native OCI-to-LXC module
├── docs/
│   ├── README.md                    # Documentation index
│   ├── deployment.md                # Multi-target deployment guides and values.yaml reference
│   ├── gitops.md                    # Flux CD, tofu-controller, and External Secrets guide
│   ├── security.md                  # Hardened container, Podman, and LXC security
│   └── testing.md                   # Validation and testing tiers
├── scripts/
│   ├── create-secrets.sh            # Install-time Kubernetes Secret generator/applier
│   └── template.sh                  # Helper script placeholder
├── .trivyignore.yaml                # Scoped Trivy config exceptions (KSV-0014)
├── trivy.yaml                       # Trivy configuration referencing .trivyignore.yaml
├── compose.yml                      # Local Gitea + PostgreSQL test stack
├── hk.pkl                           # hk git hooks and checks configuration
├── mise.toml                        # Mise tools and tasks
└── README.md
```

---

## Quick Start & Tasks

### Setup

```bash
# Install tools and git hooks
mise run install
```

### Available Tasks

Run tasks with `mise run <task>`:

| Task | Description | Command |
|---|---|---|
| `install` | Install tools, set up git hooks, and apply GitHub repo settings | `hk install --mise` (depends on `repo-settings`) |
| `repo-settings` | Enable delete-branch-on-merge, security alerts, and branch ruleset via `gh` | `gh repo edit ...` |
| `hk` (or `check`) | Run all linters and hook checks | `hk check --all` |
| `compose` | Start local Gitea + PostgreSQL stack with Podman Compose | `podman compose up -d` |
| `down` | Stop local Podman Compose stack | `podman compose down` |
| `logs` | View Podman Compose logs | `podman compose logs -f` |
| `play` | Test Helm chart manifests locally with Podman Play Kube | `podman play kube rendered.yaml --publish-all` |
| `play-d` | Stop and remove Podman Play Kube pods | `podman play kube rendered.yaml --down` |
| `secrets` | Generate and apply install-time Kubernetes Secret (`gitea-secrets`) | `./scripts/create-secrets.sh` |
| `helm-d` | Build Helm chart dependencies | `helm dependency build deploy/helm/` |
| `helm-l` | Lint Helm chart | `helm lint deploy/helm/` |
| `helm-t` | Render Helm chart templates to `rendered.yaml` | `helm template test deploy/helm/ > rendered.yaml` |
| `helm-i` | Install Helm chart to current Kubernetes cluster | `helm install test deploy/helm/` |
| `helm-u` | Uninstall Helm chart release from cluster | `helm uninstall test` |
| `tofu-init [target]` | Initialize OpenTofu for a target (default: `proxmox/quadlets`) | `tofu -chdir=deploy/tofu/<target> init` |
| `tofu-fmt` | Format all OpenTofu files under `deploy/tofu/` | `tofu fmt -recursive deploy/tofu` |
| `tofu-validate [target]` | Validate OpenTofu config (target or all targets) | `tofu -chdir=deploy/tofu/<target> validate` |
| `tofu-plan [target]` | Plan OpenTofu changes (default: `proxmox/quadlets`) | `tofu -chdir=deploy/tofu/<target> plan` |
| `tofu-apply [target]` | Apply OpenTofu config (default: `proxmox/quadlets`) | `tofu -chdir=deploy/tofu/<target> apply` |
| `tofu-destroy [target]` | Destroy OpenTofu resources (default: `proxmox/quadlets`) | `tofu -chdir=deploy/tofu/<target> destroy` |
| `tofu-test [target]` | One-command test deploy using `terraform.tfvars` & `~/.ssh/proxmox_lab` | `tofu init && tofu apply` (default: `proxmox/quadlets`) |
| `tofu-test-d [target]` | Destroy test deployment for a target | `tofu destroy` (default: `proxmox/quadlets`) |
| `tofu-docs [target]` | Regenerate OpenTofu README docs (target or all targets) | `terraform-docs markdown table ...` |
| `ansible-check [target]` | Dry-run bundled Ansible playbook (default: `proxmox/quadlets`) | `ansible-playbook --check --diff ...` |
| `ansible-deploy [target]` | Deploy Quadlet units with bundled Ansible (default: `proxmox/quadlets`) | `ansible-playbook ...` |
| `trivy-config` | Scan `deploy/` for IaC misconfigurations | `trivy config --severity CRITICAL,HIGH --exit-code 1 deploy` |
| `trivy-fs` | Scan repository filesystem for security vulnerabilities | `trivy fs .` |

---

## Conventional Commits & Releases

Commits must follow the [Conventional Commits](https://www.conventionalcommits.org/) specification:
- `feat: add new feature` -> Triggers a **minor** release (e.g., `v0.1.0` -> `v0.2.0`).
- `fix: resolve issue` -> Triggers a **patch** release (e.g., `v0.1.0` -> `v0.1.1`).
- `feat!: breaking change` -> Triggers a **major** release.
- `chore:`, `docs:`, `ci:`, `test:`, `refactor:` -> Maintenance changes (no release bump).

Upon merging to `main`, the `release.yml` workflow automatically computes the next version, updates `version` and `appVersion` in `deploy/helm/Chart.yaml`, creates a Git tag, publishes a GitHub Release, and publishes the Helm chart (`oci://ghcr.io/joeckr/charts/lab-gitea`) and OpenTofu Proxmox modules (`oci://ghcr.io/joeckr/tofu/proxmox/quadlets/lab-gitea` and `oci://ghcr.io/joeckr/tofu/proxmox/oci/lab-gitea`) to GHCR.

## License

Please refer to the `LICENSE` file for details.
