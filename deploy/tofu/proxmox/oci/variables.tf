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
  description = "Target Proxmox VE node name (requires Proxmox VE 9.1+ for native OCI image support)"
  type        = string
}

variable "vm_id" {
  description = "Optional explicit LXC container ID (null lets Proxmox assign the next available ID)"
  type        = number
  default     = null
}

variable "hostname" {
  description = "Hostname for the OCI-backed LXC container"
  type        = string
  default     = "gitea"
}

variable "description" {
  description = "Container description shown in Proxmox VE"
  type        = string
  default     = "Gitea native OCI LXC container managed by OpenTofu"
}

variable "tags" {
  description = "Tags applied to the LXC container in Proxmox VE"
  type        = list(string)
  default     = ["lab", "tofu", "oci", "gitea"]
}

variable "unprivileged" {
  description = "Run the LXC container as unprivileged (recommended)"
  type        = bool
  default     = true
}

variable "start_on_boot" {
  description = "Start the container automatically when the Proxmox node boots"
  type        = bool
  default     = false
}

variable "oci_image_reference" {
  description = "Fully qualified OCI container image reference to pull on Proxmox VE 9.1+"
  type        = string
  default     = "docker.gitea.com/gitea:1.23.7-rootless"
}

variable "oci_image_file_name" {
  description = "Optional custom filename for the pulled OCI image tar in the template datastore"
  type        = string
  default     = null
}

variable "template_datastore_id" {
  description = "Proxmox datastore ID where pulled OCI image tarballs are stored"
  type        = string
  default     = "local"
}

variable "os_type" {
  description = "LXC OS type for the OCI image ('unmanaged' is recommended for OCI application containers)"
  type        = string
  default     = "unmanaged"
}

variable "cpu_cores" {
  description = "Number of CPU cores allocated to the container"
  type        = number
  default     = 2
}

variable "memory_mb" {
  description = "Dedicated memory in MiB"
  type        = number
  default     = 1024
}

variable "swap_mb" {
  description = "Swap memory in MiB"
  type        = number
  default     = 512
}

variable "datastore_id" {
  description = "Proxmox datastore ID for the container root disk"
  type        = string
  default     = "local-lvm"
}

variable "disk_size_gb" {
  description = "Root filesystem size in GiB"
  type        = number
  default     = 16
}

variable "network_bridge" {
  description = "Proxmox network bridge for eth0"
  type        = string
  default     = "vmbr0"
}

variable "ipv4_address" {
  description = "IPv4 CIDR address (e.g. 192.168.1.50/24) or 'dhcp' (managed by Proxmox host via host_managed = true)"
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

variable "environment_variables" {
  description = "Non-sensitive environment variables passed into the OCI LXC container"
  type        = map(string)
  default     = {}
}

variable "app_secrets" {
  description = "Sensitive environment variables merged into the OCI LXC container (e.g. from ESO via Flux varsFrom)"
  type        = map(string)
  default     = {}
  sensitive   = true
}
