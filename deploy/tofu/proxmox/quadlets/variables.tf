variable "proxmox_endpoint" {
  description = "Proxmox VE API endpoint URL (e.g. https://pve.example.com:8006/)"
  type        = string
}

variable "proxmox_api_token" {
  description = "Proxmox VE API token (user@realm!token-id=secret). Leave null to use PROXMOX_VE_API_TOKEN env var."
  type        = string
  default     = null
  sensitive   = true
}

variable "proxmox_insecure" {
  description = "Skip TLS certificate verification when connecting to Proxmox VE"
  type        = bool
  default     = false
}

variable "node_name" {
  description = "Target Proxmox VE node name"
  type        = string
}

variable "vm_id" {
  description = "Optional explicit LXC container ID (null lets Proxmox assign the next available ID)"
  type        = number
  default     = null
}

variable "hostname" {
  description = "Hostname for the LXC container"
  type        = string
  default     = "gitea"
}

variable "description" {
  description = "Container description shown in Proxmox VE"
  type        = string
  default     = "Gitea LXC container managed by OpenTofu"
}

variable "tags" {
  description = "Tags applied to the LXC container in Proxmox VE"
  type        = list(string)
  default     = ["lab", "gitea", "tofu"]
}

variable "unprivileged" {
  description = "Run the LXC container as unprivileged (recommended)"
  type        = bool
  default     = true
}

variable "start_on_boot" {
  description = "Start the container automatically when the Proxmox node boots"
  type        = bool
  default     = true
}

variable "cpu_cores" {
  description = "Number of CPU cores allocated to the container"
  type        = number
  default     = 2
}

variable "memory_mb" {
  description = "Dedicated memory in MiB"
  type        = number
  default     = 2048
}

variable "swap_mb" {
  description = "Swap memory in MiB"
  type        = number
  default     = 1024
}

variable "datastore_id" {
  description = "Proxmox datastore ID for the container root disk"
  type        = string
  default     = "local-lvm"
}

variable "disk_size_gb" {
  description = "Root filesystem size in GiB"
  type        = number
  default     = 20
}

variable "template_file_id" {
  description = "Proxmox container template ID (requires Podman 4.4+ for Quadlet, e.g. Debian 13+: local:vztmpl/debian-13-standard_13.1-2_amd64.tar.zst)"
  type        = string
}

variable "os_type" {
  description = "Container OS type (e.g. debian, ubuntu, alpine)"
  type        = string
  default     = "debian"
}

variable "network_bridge" {
  description = "Proxmox network bridge for eth0"
  type        = string
  default     = "vmbr0"
}

variable "ipv4_address" {
  description = "IPv4 CIDR address (e.g. 192.168.1.50/24) or 'dhcp'"
  type        = string
  default     = "dhcp"
}

variable "ipv4_gateway" {
  description = "IPv4 gateway address (leave null when using DHCP)"
  type        = string
  default     = null
}

variable "vlan_id" {
  description = "Optional VLAN tag for eth0"
  type        = number
  default     = null
}

variable "ssh_public_keys" {
  description = "List of SSH public keys injected into the container root user"
  type        = list(string)
  default     = []
}

variable "enable_ansible" {
  description = "Run the Ansible playbook to render deploy/helm/ and deploy a Quadlet .kube unit after provisioning the LXC"
  type        = bool
  default     = true
}

variable "ansible_user" {
  description = "SSH user for Ansible connections to the LXC"
  type        = string
  default     = "root"
}

variable "ansible_host" {
  description = "Optional override for Ansible target IP/hostname (defaults to the LXC eth0 IPv4 address)"
  type        = string
  default     = null
}

variable "ansible_ssh_private_key_file" {
  description = "Path to the SSH private key used by Ansible (e.g. mounted from a Kubernetes Secret in Flux tofu-controller)"
  type        = string
  default     = null
}

variable "ansible_ssh_common_args" {
  description = "Extra SSH flags passed to Ansible (defaults to accepting new host keys for ephemeral Flux runners)"
  type        = string
  default     = "-o StrictHostKeyChecking=accept-new"
}

variable "helm_chart_ref" {
  description = "Helm chart OCI URL (e.g. oci://ghcr.io/joeckr/charts/lab-gitea) or local path (e.g. ../../../helm)"
  type        = string
  default     = "oci://ghcr.io/joeckr/charts/lab-gitea"
}

variable "helm_chart_version" {
  description = "Optional Helm chart version when using an OCI chart reference (e.g. 0.1.0)"
  type        = string
  default     = null
}

variable "publish_ports" {
  description = "List of host:container port mappings published by the Quadlet .kube unit (HTTP 3000, SSH 2222)"
  type        = list(string)
  default     = ["3000:3000", "2222:2222"]
}

variable "app_secrets" {
  description = "Sensitive key/value pairs rendered into the Gitea Helm Secret for Quadlet (db-password, secret-key, internal-token, jwt-secret, oidc-client-id, oidc-client-secret; 0600 manifest)"
  type        = map(string)
  default     = {}
  sensitive   = true
}
