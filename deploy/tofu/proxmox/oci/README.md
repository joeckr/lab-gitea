# Proxmox Native OCI-to-LXC (OpenTofu — Experimental)

Self-contained, OCI-publishable OpenTofu module for running the **Gitea** container image (`dhi.io/gitea:1.27.3-debian13`) directly as an unprivileged Proxmox VE 9.1+ LXC container using `proxmox_oci_image` and `proxmox_virtual_environment_container` via the [`bpg/proxmox`](https://registry.terraform.io/providers/bpg/proxmox/latest/docs) provider.

> [!WARNING]
> **Experimental / May Be Untested:** Native OCI-to-LXC is a new deployment capability released in Proxmox VE 9.1+ and is **not guaranteed to work** — this target is experimental, may be untested, and is included for experimentation. Unlike [`proxmox/quadlets`](../quadlets/), this experimental target runs only the single Gitea container image directly on Proxmox VE 9.1+ without Ansible, SSH, Podman Quadlets, or `deploy/helm/`. Configure SQLite or an external PostgreSQL database via `environment_variables` / `app_secrets`, or prefer [`proxmox/quadlets`](../quadlets/) for the full Gitea + PostgreSQL Podman Quadlet stack.

## Prerequisites

- [OpenTofu](https://opentofu.org/) (`mise install` installs `opentofu` automatically)
- Proxmox VE **9.1+** with an API token (no OS template, SSH key, or Ansible required)

## Quick Start (Local)

1. Export your Proxmox VE API token:
   ```sh
   export PROXMOX_VE_API_TOKEN='user@pam!token-id=token-secret'
   ```
2. Run the one-command test helper (creates `terraform.tfvars` on first run):
   ```sh
   mise run tofu-test proxmox/oci
   ```
3. Tear down when finished:
   ```sh
   mise run tofu-test-d proxmox/oci
   ```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.6.0 |
| <a name="requirement_proxmox"></a> [proxmox](#requirement\_proxmox) | ~> 0.78 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_proxmox"></a> [proxmox](#provider\_proxmox) | 0.126.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [proxmox_oci_image.gitea](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/oci_image) | resource |
| [proxmox_virtual_environment_container.gitea](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_container) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_app_secrets"></a> [app\_secrets](#input\_app\_secrets) | Sensitive environment variables merged into the OCI LXC container (e.g. from ESO via Flux varsFrom) | `map(string)` | `{}` | no |
| <a name="input_cpu_cores"></a> [cpu\_cores](#input\_cpu\_cores) | Number of CPU cores allocated to the container | `number` | `2` | no |
| <a name="input_datastore_id"></a> [datastore\_id](#input\_datastore\_id) | Proxmox datastore ID for the container root disk | `string` | `"local-lvm"` | no |
| <a name="input_description"></a> [description](#input\_description) | Container description shown in Proxmox VE | `string` | `"Gitea native OCI LXC container managed by OpenTofu"` | no |
| <a name="input_disk_size_gb"></a> [disk\_size\_gb](#input\_disk\_size\_gb) | Root filesystem size in GiB | `number` | `16` | no |
| <a name="input_environment_variables"></a> [environment\_variables](#input\_environment\_variables) | Non-sensitive environment variables passed into the OCI LXC container | `map(string)` | `{}` | no |
| <a name="input_hostname"></a> [hostname](#input\_hostname) | Hostname for the OCI-backed LXC container | `string` | `"gitea"` | no |
| <a name="input_ipv4_address"></a> [ipv4\_address](#input\_ipv4\_address) | IPv4 CIDR address (e.g. 192.168.1.50/24) or 'dhcp' (managed by Proxmox host via host\_managed = true) | `string` | `"dhcp"` | no |
| <a name="input_ipv4_gateway"></a> [ipv4\_gateway](#input\_ipv4\_gateway) | IPv4 gateway address (leave null when using DHCP) | `string` | `null` | no |
| <a name="input_memory_mb"></a> [memory\_mb](#input\_memory\_mb) | Dedicated memory in MiB | `number` | `1024` | no |
| <a name="input_network_bridge"></a> [network\_bridge](#input\_network\_bridge) | Proxmox network bridge for eth0 | `string` | `"vmbr0"` | no |
| <a name="input_node_name"></a> [node\_name](#input\_node\_name) | Target Proxmox VE node name (requires Proxmox VE 9.1+ for native OCI image support) | `string` | n/a | yes |
| <a name="input_oci_image_file_name"></a> [oci\_image\_file\_name](#input\_oci\_image\_file\_name) | Optional custom filename for the pulled OCI image tar in the template datastore | `string` | `null` | no |
| <a name="input_oci_image_reference"></a> [oci\_image\_reference](#input\_oci\_image\_reference) | Fully qualified OCI container image reference to pull on Proxmox VE 9.1+ | `string` | `"dhi.io/gitea:1.27.3-debian13"` | no |
| <a name="input_os_type"></a> [os\_type](#input\_os\_type) | LXC OS type for the OCI image ('unmanaged' is recommended for OCI application containers) | `string` | `"unmanaged"` | no |
| <a name="input_proxmox_api_token"></a> [proxmox\_api\_token](#input\_proxmox\_api\_token) | Proxmox VE API token (user@realm!token-id=secret). Leave null to use PROXMOX\_VE\_API\_TOKEN env var. | `string` | `null` | no |
| <a name="input_proxmox_endpoint"></a> [proxmox\_endpoint](#input\_proxmox\_endpoint) | Proxmox VE API endpoint URL (e.g. https://pve.example.com:8006/) | `string` | n/a | yes |
| <a name="input_proxmox_insecure"></a> [proxmox\_insecure](#input\_proxmox\_insecure) | Skip TLS certificate verification when connecting to Proxmox VE | `bool` | `false` | no |
| <a name="input_start_on_boot"></a> [start\_on\_boot](#input\_start\_on\_boot) | Start the container automatically when the Proxmox node boots | `bool` | `false` | no |
| <a name="input_swap_mb"></a> [swap\_mb](#input\_swap\_mb) | Swap memory in MiB | `number` | `512` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to the LXC container in Proxmox VE | `list(string)` | <pre>[<br/>  "lab",<br/>  "tofu",<br/>  "oci",<br/>  "gitea"<br/>]</pre> | no |
| <a name="input_template_datastore_id"></a> [template\_datastore\_id](#input\_template\_datastore\_id) | Proxmox datastore ID where pulled OCI image tarballs are stored | `string` | `"local"` | no |
| <a name="input_unprivileged"></a> [unprivileged](#input\_unprivileged) | Run the LXC container as unprivileged (recommended) | `bool` | `true` | no |
| <a name="input_vlan_id"></a> [vlan\_id](#input\_vlan\_id) | Optional VLAN tag for eth0 | `number` | `null` | no |
| <a name="input_vm_id"></a> [vm\_id](#input\_vm\_id) | Optional explicit LXC container ID (null lets Proxmox assign the next available ID) | `number` | `null` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_container_id"></a> [container\_id](#output\_container\_id) | Proxmox VE VMID of the provisioned OCI LXC container |
| <a name="output_hostname"></a> [hostname](#output\_hostname) | Configured hostname of the OCI LXC container |
| <a name="output_ipv4_addresses"></a> [ipv4\_addresses](#output\_ipv4\_addresses) | IPv4 addresses reported by the container network interfaces |
| <a name="output_node_name"></a> [node\_name](#output\_node\_name) | Proxmox VE node hosting the OCI LXC container |
| <a name="output_oci_image_id"></a> [oci\_image\_id](#output\_oci\_image\_id) | Proxmox datastore volume ID of the pulled OCI image |
<!-- END_TF_DOCS -->
