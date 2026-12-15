resource "proxmox_oci_image" "gitea" {
  node_name    = var.node_name
  datastore_id = var.template_datastore_id
  reference    = var.oci_image_reference
  file_name    = var.oci_image_file_name
}

resource "proxmox_virtual_environment_container" "gitea" {
  description   = var.description
  node_name     = var.node_name
  vm_id         = var.vm_id
  tags          = var.tags
  unprivileged  = var.unprivileged
  start_on_boot = var.start_on_boot

  cpu {
    cores = var.cpu_cores
  }

  memory {
    dedicated = var.memory_mb
    swap      = var.swap_mb
  }

  disk {
    datastore_id = var.datastore_id
    size         = var.disk_size_gb
  }

  operating_system {
    template_file_id = proxmox_oci_image.gitea.id
    type             = var.os_type
  }

  network_interface {
    name         = "eth0"
    bridge       = var.network_bridge
    vlan_id      = var.vlan_id
    host_managed = true
  }

  initialization {
    hostname = var.hostname

    ip_config {
      ipv4 {
        address = var.ipv4_address
        gateway = var.ipv4_gateway
      }
    }
  }

  environment_variables = merge(var.environment_variables, var.app_secrets)
}
