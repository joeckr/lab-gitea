terraform {
  required_version = ">= 1.6.0"

  # Note: When reconciled by Flux tofu-controller, state is stored in a Kubernetes
  # Secret backend automatically unless you configure a remote backend (e.g. s3) here.
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.78"
    }
    ansible = {
      source  = "ansible/ansible"
      version = "~> 1.3"
    }
  }
}
