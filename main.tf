terraform {
  required_version = ">= 1.0"
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "~> 0.7"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "libvirt" {
  uri = "qemu:///system"
}

locals {
  nodes = {
    controller = {
      name           = "openstack-controller"
      hostname       = "controller"
      memory         = var.controller_config.memory
      vcpu           = var.controller_config.vcpu
      management_ip  = var.controller_config.management_ip
      provider_ip    = var.controller_config.provider_ip
      overlay_ip     = var.controller_config.overlay_ip
      node_type      = "controller"
      interfaces     = 3
    }
    compute = {
      name           = "openstack-compute"
      hostname       = "compute"
      memory         = var.compute_config.memory
      vcpu           = var.compute_config.vcpu
      management_ip  = var.compute_config.management_ip
      provider_ip    = var.compute_config.provider_ip
      overlay_ip     = var.compute_config.overlay_ip
      node_type      = "compute"
      interfaces     = 3
    }
    storage = {
      name           = "openstack-storage"
      hostname       = "storage"
      memory         = var.storage_config.memory
      vcpu           = var.storage_config.vcpu
      management_ip  = var.storage_config.management_ip
      provider_ip    = ""
      overlay_ip     = ""
      node_type      = "storage"
      interfaces     = 1
    }
  }

  mac_addresses = {
    management = {
      controller = "52:54:00:aa:bb:01"
      compute    = "52:54:00:aa:bb:02"
      storage    = "52:54:00:aa:bb:03"
    }
    provider = {
      controller = "52:54:00:cc:dd:01"
      compute    = "52:54:00:cc:dd:02"
    }
    overlay = {
      controller = "52:54:00:ee:ff:01"
      compute    = "52:54:00:ee:ff:02"
    }
  }
}

resource "libvirt_pool" "openstack" {
  name = "openstack-pool"
  type = "dir"
  path = "/var/lib/libvirt/images/openstack"
}

resource "libvirt_network" "management" {
  name      = "openstack-management"
  mode      = "nat"
  domain    = "mgmt.${var.domain_name}"
  addresses = ["10.0.0.0/24"]
  
  dhcp {
    enabled = true
  }
  
  dns {
    enabled = true
    hosts {
      hostname = "controller"
      ip       = "10.0.0.11"
    }
    hosts {
      hostname = "compute"
      ip       = "10.0.0.21"
    }
    hosts {
      hostname = "storage"
      ip       = "10.0.0.31"
    }
  }
}

resource "libvirt_network" "provider" {
  name      = "openstack-provider"
  mode      = "nat"
  domain    = "external.${var.domain_name}"
  addresses = ["203.0.113.0/24"]
  
  dhcp {
    enabled = true
  }
  
  dns {
    enabled = true
    hosts {
      hostname = "controller-ext"
      ip       = "203.0.113.11"
    }
    hosts {
      hostname = "compute-ext"
      ip       = "203.0.113.21"
    }
  }
}

resource "libvirt_network" "overlay" {
  name      = "openstack-overlay"
  mode      = "nat"
  domain    = "tunnel.${var.domain_name}"
  addresses = ["172.16.1.0/24"]  # Updated to avoid conflict with br0
  
  dhcp {
    enabled = true
  }
  
  dns {
    enabled = true
    hosts {
      hostname = "controller-tunnel"
      ip       = "172.16.1.11"  # Updated IP
    }
    hosts {
      hostname = "compute-tunnel"  
      ip       = "172.16.1.21"  # Updated IP
    }
  }
}

resource "libvirt_volume" "ubuntu_base" {
  name   = "ubuntu-22.04-base.qcow2"
  pool   = libvirt_pool.openstack.name
  source = var.base_image_url
  format = "qcow2"
}

resource "libvirt_volume" "controller_disk" {
  name             = "controller-disk.qcow2"
  pool             = libvirt_pool.openstack.name
  base_volume_id   = libvirt_volume.ubuntu_base.id
  size             = var.controller_config.disk_size
  format           = "qcow2"
}

resource "libvirt_cloudinit_disk" "controller_cloudinit" {
  name           = "controller-cloudinit.iso"
  pool           = libvirt_pool.openstack.name
  user_data      = templatefile("${path.module}/cloud-init-user-data.yaml", {
    hostname        = "controller"
    fqdn            = "controller.${var.domain_name}"
    management_ip   = "10.0.0.11"
    provider_ip     = "203.0.113.11"
    overlay_ip      = "172.16.1.11"  # Updated IP
    ssh_key        = local.ssh_key
    node_type      = "controller"
    domain_name    = var.domain_name
  })
}

resource "libvirt_domain" "controller" {
  name   = "openstack-controller"
  memory = var.controller_config.memory
  vcpu   = var.controller_config.vcpu

  cloudinit = libvirt_cloudinit_disk.controller_cloudinit.id

  network_interface {
    network_id     = libvirt_network.management.id
    mac            = "52:54:00:aa:bb:01"
    addresses      = ["10.0.0.11"]
    wait_for_lease = true
  }

  network_interface {
    network_id = libvirt_network.provider.id
    mac        = "52:54:00:cc:dd:01"
    addresses  = ["203.0.113.11"]
  }

  network_interface {
    network_id = libvirt_network.overlay.id
    mac        = "52:54:00:ee:ff:01"
    addresses  = ["172.16.1.11"]  # Updated IP
  }

  disk {
    volume_id = libvirt_volume.controller_disk.id
  }

  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }

  graphics {
    type        = "spice"
    listen_type = "address"
    autoport    = true
  }
}

resource "libvirt_volume" "compute_disk" {
  name             = "compute-disk.qcow2"
  pool             = libvirt_pool.openstack.name
  base_volume_id   = libvirt_volume.ubuntu_base.id
  size             = var.compute_config.disk_size
  format           = "qcow2"
}

resource "libvirt_cloudinit_disk" "compute_cloudinit" {
  name           = "compute-cloudinit.iso"
  pool           = libvirt_pool.openstack.name
  user_data      = templatefile("${path.module}/cloud-init-user-data.yaml", {
    hostname        = "compute"
    fqdn            = "compute.${var.domain_name}"
    management_ip   = "10.0.0.21"
    provider_ip     = "203.0.113.21"
    overlay_ip      = "172.16.1.21"  # Updated IP
    ssh_key        = local.ssh_key
    node_type      = "compute"
    domain_name    = var.domain_name
  })
}

resource "libvirt_domain" "compute" {
  name   = "openstack-compute"
  memory = var.compute_config.memory
  vcpu   = var.compute_config.vcpu

  cloudinit = libvirt_cloudinit_disk.compute_cloudinit.id

  cpu {
    mode = "host-passthrough"
  }

  network_interface {
    network_id     = libvirt_network.management.id
    mac            = "52:54:00:aa:bb:02"
    addresses      = ["10.0.0.21"]
    wait_for_lease = true
  }

  network_interface {
    network_id = libvirt_network.provider.id
    mac        = "52:54:00:cc:dd:02"
    addresses  = ["203.0.113.21"]
  }

  network_interface {
    network_id = libvirt_network.overlay.id
    mac        = "52:54:00:ee:ff:02"
    addresses  = ["172.16.1.21"]  # Updated IP
  }

  disk {
    volume_id = libvirt_volume.compute_disk.id
  }

  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }

  graphics {
    type        = "spice"
    listen_type = "address"
    autoport    = true
  }
}

resource "libvirt_volume" "storage_disk" {
  name             = "storage-disk.qcow2"
  pool             = libvirt_pool.openstack.name
  base_volume_id   = libvirt_volume.ubuntu_base.id
  size             = var.storage_config.disk_size
  format           = "qcow2"
}

resource "libvirt_volume" "storage_cinder_disk" {
  name   = "storage-cinder-disk.qcow2"
  pool   = libvirt_pool.openstack.name
  size   = var.storage_config.cinder_size
  format = "qcow2"
}

resource "libvirt_volume" "storage_swift_disk" {
  name   = "storage-swift-disk.qcow2"
  pool   = libvirt_pool.openstack.name
  size   = var.storage_config.swift_size
  format = "qcow2"
}

resource "libvirt_volume" "storage_swift_disk2" {
  name   = "storage-swift-disk.qcow2"
  pool   = libvirt_pool.openstack.name
  size   = var.storage_config.swift_size
  format = "qcow2"
}

resource "libvirt_cloudinit_disk" "storage_cloudinit" {
  name           = "storage-cloudinit.iso"
  pool           = libvirt_pool.openstack.name
  user_data      = templatefile("${path.module}/cloud-init-user-data.yaml", {
    hostname        = "storage"
    fqdn            = "storage.${var.domain_name}"
    management_ip   = "10.0.0.31"
    provider_ip     = ""
    overlay_ip      = ""
    ssh_key        = local.ssh_key
    node_type      = "storage"
    domain_name    = var.domain_name
  })
}

resource "libvirt_domain" "storage" {
  name   = "openstack-storage"
  memory = var.storage_config.memory
  vcpu   = var.storage_config.vcpu

  cloudinit = libvirt_cloudinit_disk.storage_cloudinit.id

  network_interface {
    network_id     = libvirt_network.management.id
    mac            = "52:54:00:aa:bb:03"
    addresses      = ["10.0.0.31"]
    wait_for_lease = true
  }

  disk {
    volume_id = libvirt_volume.storage_disk.id
  }

  disk {
    volume_id = libvirt_volume.storage_cinder_disk.id
  }

  disk {
    volume_id = libvirt_volume.storage_swift_disk.id
  }
  disk {
    volume_id = libvirt_volume.storage_swift_disk2.id
  }


  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }

  graphics {
    type        = "spice"
    listen_type = "address"
    autoport    = true
  }
}
