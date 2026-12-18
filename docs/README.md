# Documentation

Detailed documentation for **lab-gitea** lives in this directory, keeping the root [`README.md`](../README.md) focused on a high-level overview and quick start.

## Contents

- [Deployment Methods](deployment.md) — Architecture, local Compose, Talos Kubernetes via Helm (Longhorn, PostgreSQL, Traefik Gateway API, Cloudflare Tunnel, Zitadel OIDC, optional SSH, `values.yaml` reference), and Proxmox VE LXC (OpenTofu + Ansible rendering Helm to Quadlet `.kube`).
- [GitOps (Flux CD & External Secrets)](gitops.md) — Reconciling Helm and Proxmox LXC (`tofu-controller` + Ansible runner) with Flux CD and ESO secret injection for `gitea-secrets`.
- [Security & Hardened Architecture](security.md) — Kubernetes Pod Security Standards (`restricted`) compliance matrix, Proxmox LXC defaults, and hardened Podman setup.
- [Testing & Validation](testing.md) — End-to-end validation workflow across Compose, Podman Play Kube, live Kubernetes clusters (including Zitadel OIDC and `HTTPRoute` verification), and OpenTofu.
