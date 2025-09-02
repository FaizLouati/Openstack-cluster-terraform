output "deployment_summary" {
  description = "Résumé complet du déploiement OpenStack"
  value = {
    cluster_name = "OpenStack Lab Environment"
    domain = var.domain_name
   
    networks = {
      management = {
        name = libvirt_network.management.name
        cidr = var.management_network_cidr
        purpose = "Communication interne entre services OpenStack"
      }
      provider = {
        name = libvirt_network.provider.name
        cidr = var.provider_network_cidr
        purpose = "Réseau externe pour instances utilisateurs"
      }
      overlay = {
        name = libvirt_network.overlay.name
        cidr = var.overlay_network_cidr
        purpose = "Tunnels VXLAN pour réseaux tenant"
      }
    }
   
    nodes = {
      for k, v in local.nodes : k => {
        name = v.name
        role = v.node_type
        resources = "${v.memory}MB RAM, ${v.vcpu} vCPU"
        management_ip = v.management_ip
        provider_ip = v.provider_ip != "" ? v.provider_ip : "N/A"
        overlay_ip = v.overlay_ip != "" ? v.overlay_ip : "N/A"
        interfaces = "${v.interfaces} interface(s)"
      }
    }
  }
}

output "management_network" {
  description = "Réseau de gestion OpenStack"
  value = {
    controller = var.controller_config.management_ip
    compute = var.compute_config.management_ip
    storage = var.storage_config.management_ip
  }
}

output "provider_network" {
  description = "Réseau provider (externe) OpenStack"
  value = {
    controller = var.controller_config.provider_ip
    compute = var.compute_config.provider_ip
    storage = "N/A - Storage node n'utilise pas le réseau provider"
  }
}

output "overlay_network" {
  description = "Réseau overlay pour tunnels VXLAN"
  value = {
    controller = var.controller_config.overlay_ip
    compute = var.compute_config.overlay_ip
    storage = "N/A - Storage node n'utilise pas le réseau overlay"
  }
}

output "ssh_connection_commands" {
  description = "Instructions pour se connecter aux nœuds OpenStack via SSH. Avant de vous connecter, enregistrez la clé privée avec la commande : 'terraform output -raw ssh_private_key > ~/.ssh/openstack_key.pem' et définissez les permissions avec : 'chmod 600 ~/.ssh/openstack_key.pem'."
  value = {
    controller = "ssh -i ~/.ssh/openstack_key.pem openstack@${var.controller_config.management_ip}",
    compute = "ssh -i ~/.ssh/openstack_key.pem openstack@${var.compute_config.management_ip}",
    storage = "ssh -i ~/.ssh/openstack_key.pem openstack@${var.storage_config.management_ip}"
  }
}

output "post_deployment_verification" {
  description = "Commandes de vérification post-déploiement"
  value = {
    check_vms = "sudo virsh list --all"
    check_networks = "sudo virsh net-list --all"
    check_dhcp_leases = {
      management = "sudo virsh net-dhcp-leases openstack-management"
      provider = "sudo virsh net-dhcp-leases openstack-provider"
      overlay = "sudo virsh net-dhcp-leases openstack-overlay"
    }
    ping_tests = [
      "ping -c 3 ${var.controller_config.management_ip}",
      "ping -c 3 ${var.compute_config.management_ip}",
      "ping -c 3 ${var.storage_config.management_ip}"
    ]
  }
}

output "openstack_installation_info" {
  description = "Informations pour l'installation OpenStack"
  value = {
    architecture = "Multi-node OpenStack deployment"
    services_distribution = {
      controller = [
        "Identity service (keystone)",
        "Image service (glance)",
        "Placement service (placement)",
        "Compute service (nova) - API only",
        "Networking service (neutron) - Server + ML2",
        "Dashboard (horizon)",
        "Block Storage (cinder) - API + Scheduler",
        "Object Storage (swift) - Proxy + Account + Container"
      ]
      compute = [
        "Compute service (nova) - Compute",
        "Networking service (neutron) - Agent (OVS + L3 + DHCP + Metadata)"
      ]
      storage = [
        "Block Storage (cinder) - Volume",
        "Object Storage (swift) - Object Server + Account + Container"
      ]
    }
    next_steps = [
      "1. Vérifier la connectivité SSH vers tous les nœuds",
      "2. Configurer NTP et synchronisation temporelle",
      "3. Installer les packages OpenStack selon la documentation officielle",
      "4. Configurer les bases de données (MariaDB sur controller)",
      "5. Configurer RabbitMQ (sur controller)",
      "6. Installer et configurer chaque service OpenStack dans l'ordre",
      "7. Configurer Swift Object Storage avec les volumes dédiés"
    ]
    documentation = "https://docs.openstack.org/install-guide/"
  }
}

output "architecture_compliance" {
  description = "Conformité avec l'architecture OpenStack officielle"
  value = {
    management_network = "✓ Conforme - ${var.management_network_cidr}"
    provider_network = "✓ Conforme - ${var.provider_network_cidr} (simulation externe)"
    overlay_network = "✓ Conforme - ${var.overlay_network_cidr} pour tunnels"
    storage_network = "✓ Simplifié - Utilise management network"
    node_interfaces = {
      controller = "3 interfaces (management, provider, overlay)"
      compute = "3 interfaces (management, provider, overlay)"
      storage = "1 interface (management seulement)"
    }
    openstack_services_ready = "✓ Tous les nœuds configurés selon documentation officielle"
  }
}

output "ssh_private_key" {
  value = tls_private_key.ssh_key.private_key_pem
  sensitive = true
  description = "Clé privée SSH pour les nœuds OpenStack. Enregistrez cette clé avec la commande : 'terraform output -raw ssh_private_key > ~/.ssh/openstack_key.pem' et définissez les permissions avec : 'chmod 600 ~/.ssh/openstack_key.pem'. Utilisez-la pour vous connecter aux nœuds (voir ssh_connection_commands)."
}
