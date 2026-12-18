# Ansible (`deploy/tofu/proxmox/quadlets/ansible/`)

Bundled Ansible playbook inside the `proxmox/quadlets` OpenTofu module so the module is self-contained and publishable as an OCI artifact.

It renders the `lab-gitea` Helm chart (`helm_chart_ref` — either an OCI chart URL like `oci://ghcr.io/joeckr/charts/lab-gitea` or a local path like `../../../helm`) on the control node into a Kubernetes YAML manifest (with Kubernetes `Ingress` and Gateway API `HTTPRoute` disabled), installs Podman on the target LXC host, and deploys it as a native **Podman Quadlet `.kube` unit** (`/etc/containers/systemd/gitea.kube`).

## Prerequisites

- [Ansible](https://docs.ansible.com/) (`ansible-playbook`) and [Helm](https://helm.sh/) (`helm`) on the control node (or in the Flux `tofu-controller` runner image)
- SSH access to the target host (only `podman` is installed on the target host)

## Quick Start (Standalone)

1. Copy the example inventory and set your target host IP:
   ```sh
   cp deploy/tofu/proxmox/quadlets/ansible/inventory.example.yml deploy/tofu/proxmox/quadlets/ansible/inventory.yml
   ```
2. Preview changes in dry-run mode:
   ```sh
   mise run ansible-check
   ```
3. Apply the playbook:
   ```sh
   mise run ansible-deploy
   ```
