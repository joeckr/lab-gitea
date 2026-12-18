# Proxmox Quadlets (OpenTofu + Ansible)

Self-contained, OCI-publishable OpenTofu module for provisioning an unprivileged Proxmox VE LXC container for **Gitea** using the [`bpg/proxmox`](https://registry.terraform.io/providers/bpg/proxmox/latest/docs) provider and configuring it via the [`ansible/ansible`](https://registry.terraform.io/providers/ansible/ansible/latest/docs) provider, which renders the `lab-gitea` Helm chart (`helm_chart_ref`) into a Podman Quadlet `.kube` unit via [`ansible/playbook.yml`](ansible/playbook.yml).

Designed to work both locally and under **Flux CD `tofu-controller`** with an Ansible + Helm runner image and **External Secrets Operator (ESO)**.

> [!WARNING]
> **May Be Untested:** Proxmox LXC deployments may be untested and are not guaranteed to work out of the box. This target renders the Helm chart into a Podman Quadlet `.kube` unit inside the LXC — if changes are made to `deploy/helm/` or if the chart is not designed specifically for Podman Quadlets, it may require some tweaking or corrections to work.

## Prerequisites

- [OpenTofu](https://opentofu.org/) (`mise install` installs `opentofu` automatically)
- `ansible-playbook` and `helm` in `PATH` when `enable_ansible = true` (included in a custom Ansible + Helm `tf-runner` image for Flux `tofu-controller`)
- A Proxmox VE host with an API token and a downloaded LXC container template

## Quick Start (Local)

1. Copy the example variables file and fill in your environment values:
   ```sh
   cp deploy/tofu/proxmox/quadlets/terraform.tfvars.example deploy/tofu/proxmox/quadlets/terraform.tfvars
   ```
2. Export your Proxmox VE API token:
   ```sh
   export PROXMOX_VE_API_TOKEN="user@pam!token-id=token-secret"
   ```
3. Initialize, validate, plan, and apply:
   ```sh
   mise run tofu-init
   mise run tofu-validate
   mise run tofu-plan
   mise run tofu-apply
   ```
4. Tear down when finished:
   ```sh
   mise run tofu-destroy
   ```

## GitOps (Flux CD `tofu-controller` + External Secrets)

See [`docs/gitops.md`](../../../../docs/gitops.md) for complete Flux `Terraform` CR, `HelmRelease`, and `ExternalSecret` examples.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.6.0 |
| <a name="requirement_ansible"></a> [ansible](#requirement\_ansible) | ~> 1.3 |
| <a name="requirement_proxmox"></a> [proxmox](#requirement\_proxmox) | ~> 0.78 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_ansible"></a> [ansible](#provider\_ansible) | 1.5.2 |
| <a name="provider_proxmox"></a> [proxmox](#provider\_proxmox) | 0.125.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [ansible_playbook.gitea](https://registry.terraform.io/providers/ansible/ansible/latest/docs/resources/playbook) | resource |
| [proxmox_virtual_environment_container.gitea](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_container) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_ansible_host"></a> [ansible\_host](#input\_ansible\_host) | Optional override for Ansible target IP/hostname (defaults to the LXC eth0 IPv4 address) | `string` | `null` | no |
| <a name="input_ansible_ssh_common_args"></a> [ansible\_ssh\_common\_args](#input\_ansible\_ssh\_common\_args) | Extra SSH flags passed to Ansible (defaults to accepting new host keys for ephemeral Flux runners) | `string` | `"-o StrictHostKeyChecking=accept-new"` | no |
| <a name="input_ansible_ssh_private_key_file"></a> [ansible\_ssh\_private\_key\_file](#input\_ansible\_ssh\_private\_key\_file) | Path to the SSH private key used by Ansible (e.g. mounted from a Kubernetes Secret in Flux tofu-controller) | `string` | `null` | no |
| <a name="input_ansible_user"></a> [ansible\_user](#input\_ansible\_user) | SSH user for Ansible connections to the LXC | `string` | `"root"` | no |
| <a name="input_app_secrets"></a> [app\_secrets](#input\_app\_secrets) | Sensitive key/value pairs rendered into the Gitea Helm Secret for Quadlet (db-password, secret-key, internal-token, jwt-secret, oidc-client-id, oidc-client-secret; 0600 manifest) | `map(string)` | `{}` | no |
| <a name="input_cpu_cores"></a> [cpu\_cores](#input\_cpu\_cores) | Number of CPU cores allocated to the container | `number` | `2` | no |
| <a name="input_datastore_id"></a> [datastore\_id](#input\_datastore\_id) | Proxmox datastore ID for the container root disk | `string` | `"local-lvm"` | no |
| <a name="input_description"></a> [description](#input\_description) | Container description shown in Proxmox VE | `string` | `"Gitea LXC container managed by OpenTofu"` | no |
| <a name="input_disk_size_gb"></a> [disk\_size\_gb](#input\_disk\_size\_gb) | Root filesystem size in GiB | `number` | `20` | no |
| <a name="input_enable_ansible"></a> [enable\_ansible](#input\_enable\_ansible) | Run the Ansible playbook to render deploy/helm/ and deploy a Quadlet .kube unit after provisioning the LXC | `bool` | `true` | no |
| <a name="input_helm_chart_ref"></a> [helm\_chart\_ref](#input\_helm\_chart\_ref) | Helm chart OCI URL (e.g. oci://ghcr.io/joeckr/charts/lab-gitea) or local path (e.g. ../../../helm) | `string` | `"oci://ghcr.io/joeckr/charts/lab-gitea"` | no |
| <a name="input_helm_chart_version"></a> [helm\_chart\_version](#input\_helm\_chart\_version) | Optional Helm chart version when using an OCI chart reference (e.g. 0.1.0) | `string` | `null` | no |
| <a name="input_hostname"></a> [hostname](#input\_hostname) | Hostname for the LXC container | `string` | `"gitea"` | no |
| <a name="input_ipv4_address"></a> [ipv4\_address](#input\_ipv4\_address) | IPv4 CIDR address (e.g. 192.168.1.50/24) or 'dhcp' | `string` | `"dhcp"` | no |
| <a name="input_ipv4_gateway"></a> [ipv4\_gateway](#input\_ipv4\_gateway) | IPv4 gateway address (leave null when using DHCP) | `string` | `null` | no |
| <a name="input_memory_mb"></a> [memory\_mb](#input\_memory\_mb) | Dedicated memory in MiB | `number` | `2048` | no |
| <a name="input_network_bridge"></a> [network\_bridge](#input\_network\_bridge) | Proxmox network bridge for eth0 | `string` | `"vmbr0"` | no |
| <a name="input_node_name"></a> [node\_name](#input\_node\_name) | Target Proxmox VE node name | `string` | n/a | yes |
| <a name="input_os_type"></a> [os\_type](#input\_os\_type) | Container OS type (e.g. debian, ubuntu, alpine) | `string` | `"debian"` | no |
| <a name="input_proxmox_api_token"></a> [proxmox\_api\_token](#input\_proxmox\_api\_token) | Proxmox VE API token (user@realm!token-id=secret). Leave null to use PROXMOX\_VE\_API\_TOKEN env var. | `string` | `null` | no |
| <a name="input_proxmox_endpoint"></a> [proxmox\_endpoint](#input\_proxmox\_endpoint) | Proxmox VE API endpoint URL (e.g. https://pve.example.com:8006/) | `string` | n/a | yes |
| <a name="input_proxmox_insecure"></a> [proxmox\_insecure](#input\_proxmox\_insecure) | Skip TLS certificate verification when connecting to Proxmox VE | `bool` | `false` | no |
| <a name="input_publish_ports"></a> [publish\_ports](#input\_publish\_ports) | List of host:container port mappings published by the Quadlet .kube unit (HTTP 3000, SSH 2222) | `list(string)` | <pre>[<br/>  "3000:3000",<br/>  "2222:2222"<br/>]</pre> | no |
| <a name="input_ssh_public_keys"></a> [ssh\_public\_keys](#input\_ssh\_public\_keys) | List of SSH public keys injected into the container root user | `list(string)` | `[]` | no |
| <a name="input_start_on_boot"></a> [start\_on\_boot](#input\_start\_on\_boot) | Start the container automatically when the Proxmox node boots | `bool` | `true` | no |
| <a name="input_swap_mb"></a> [swap\_mb](#input\_swap\_mb) | Swap memory in MiB | `number` | `1024` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to the LXC container in Proxmox VE | `list(string)` | <pre>[<br/>  "lab",<br/>  "gitea",<br/>  "tofu"<br/>]</pre> | no |
| <a name="input_template_file_id"></a> [template\_file\_id](#input\_template\_file\_id) | Proxmox container template ID (requires Podman 4.4+ for Quadlet, e.g. Debian 13+: local:vztmpl/debian-13-standard\_13.1-2\_amd64.tar.zst) | `string` | n/a | yes |
| <a name="input_unprivileged"></a> [unprivileged](#input\_unprivileged) | Run the LXC container as unprivileged (recommended) | `bool` | `true` | no |
| <a name="input_vlan_id"></a> [vlan\_id](#input\_vlan\_id) | Optional VLAN tag for eth0 | `number` | `null` | no |
| <a name="input_vm_id"></a> [vm\_id](#input\_vm\_id) | Optional explicit LXC container ID (null lets Proxmox assign the next available ID) | `number` | `null` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_container_id"></a> [container\_id](#output\_container\_id) | Proxmox VE VMID of the provisioned LXC container |
| <a name="output_hostname"></a> [hostname](#output\_hostname) | Configured hostname of the LXC container |
| <a name="output_ipv4_addresses"></a> [ipv4\_addresses](#output\_ipv4\_addresses) | IPv4 addresses reported by the container network interfaces |
| <a name="output_node_name"></a> [node\_name](#output\_node\_name) | Proxmox VE node hosting the LXC container |
<!-- END_TF_DOCS -->
