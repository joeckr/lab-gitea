output "container_id" {
  description = "Proxmox VE VMID of the provisioned LXC container"
  value       = proxmox_virtual_environment_container.gitea.id
}

output "hostname" {
  description = "Configured hostname of the LXC container"
  value       = var.hostname
}

output "node_name" {
  description = "Proxmox VE node hosting the LXC container"
  value       = proxmox_virtual_environment_container.gitea.node_name
}

output "ipv4_addresses" {
  description = "IPv4 addresses reported by the container network interfaces"
  value       = proxmox_virtual_environment_container.gitea.ipv4
}
