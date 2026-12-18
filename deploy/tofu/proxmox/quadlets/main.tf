resource "proxmox_virtual_environment_container" "gitea" {
  description   = var.description
  node_name     = var.node_name
  vm_id         = var.vm_id
  tags          = var.tags
  unprivileged  = var.unprivileged
  start_on_boot = var.start_on_boot

  features {
    nesting = true
  }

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
    template_file_id = var.template_file_id
    type             = var.os_type
  }

  network_interface {
    name    = "eth0"
    bridge  = var.network_bridge
    vlan_id = var.vlan_id
  }

  initialization {
    hostname = var.hostname

    ip_config {
      ipv4 {
        address = var.ipv4_address
        gateway = var.ipv4_gateway
      }
    }

    user_account {
      keys = var.ssh_public_keys
    }
  }

  wait_for_ip {
    ipv4 = true
  }
}

locals {
  lxc_ipv4 = (
    var.ansible_host != null
    ? var.ansible_host
    : (
      var.ipv4_address != "dhcp"
      ? split("/", var.ipv4_address)[0]
      : try(proxmox_virtual_environment_container.gitea.ipv4["eth0"], "")
    )
  )

  resolved_helm_chart_ref = (
    can(regex("^(oci|https?)://|^/", var.helm_chart_ref))
    ? var.helm_chart_ref
    : abspath("${path.module}/${var.helm_chart_ref}")
  )

  # Re-run Ansible automatically whenever the bundled playbook or Helm chart ref/version changes.
  deploy_config_hash = sha256(join("|", [
    filesha256("${path.module}/ansible/playbook.yml"),
    var.hostname,
    local.resolved_helm_chart_ref,
    coalesce(var.helm_chart_version, "latest"),
    join(",", var.publish_ports),
  ]))
}

resource "ansible_playbook" "gitea" {
  count = var.enable_ansible ? 1 : 0

  playbook   = "${path.module}/ansible/playbook.yml"
  name       = local.lxc_ipv4
  groups     = ["lab_hosts"]
  replayable = true

  extra_vars = merge(
    {
      ansible_host            = local.lxc_ipv4
      ansible_user            = var.ansible_user
      ansible_ssh_common_args = var.ansible_ssh_common_args
      deploy_config_hash      = local.deploy_config_hash
      service_name            = var.hostname
      helm_chart_ref          = local.resolved_helm_chart_ref
      publish_ports_json      = jsonencode(var.publish_ports)
      app_secrets_json        = jsonencode(var.app_secrets)
    },
    var.helm_chart_version != null ? {
      helm_chart_version = var.helm_chart_version
    } : {},
    var.ansible_ssh_private_key_file != null ? {
      ansible_ssh_private_key_file = var.ansible_ssh_private_key_file
    } : {},
  )

  depends_on = [proxmox_virtual_environment_container.gitea]
}
