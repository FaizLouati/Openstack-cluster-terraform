variable "domain_name" {
  description = "Nom de domaine pour l'environnement OpenStack"
  type        = string
  default     = "openstack.local"
}

variable "base_image_url" {
  description = "URL de l'image Ubuntu Cloud"
  type        = string
  default     = "https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img"
}

variable "management_network_cidr" {
  description = "CIDR du réseau de gestion (Management Network)"
  type        = string
  default     = "10.0.0.0/24"
  validation {
    condition     = can(cidrhost(var.management_network_cidr, 0))
    error_message = "Le CIDR du réseau management doit être valide."
  }
}

variable "provider_network_cidr" {
  description = "CIDR du réseau provider (Provider Network - externe)"
  type        = string
  default     = "203.0.113.0/24"
  validation {
    condition     = can(cidrhost(var.provider_network_cidr, 0))
    error_message = "Le CIDR du réseau provider doit être valide."
  }
}

variable "overlay_network_cidr" {
  description = "CIDR du réseau overlay (Self-service/Overlay Network)"
  type        = string
  default     = "192.168.1.0/24"
  validation {
    condition     = can(cidrhost(var.overlay_network_cidr, 0))
    error_message = "Le CIDR du réseau overlay doit être valide."
  }
}

variable "controller_config" {
  description = "Configuration du Controller Node"
  type = object({
    name           = string
    memory         = number
    vcpu           = number
    disk_size      = number
    management_ip  = string
    provider_ip    = string
    overlay_ip     = string
  })
  default = {
    name           = "openstack-controller"
    memory     = 6144          # 6GB RAM
    vcpu       = 5             # 5 vCPU
    disk_size  = 21474836480   # ~20GB

    management_ip  = "10.0.0.11"
    provider_ip    = "203.0.113.11"
    overlay_ip     = "192.168.1.11"
  }
}

variable "compute_config" {
  description = "Configuration du Compute Node"
  type = object({
    name           = string
    memory         = number
    vcpu           = number
    disk_size      = number
    management_ip  = string
    provider_ip    = string
    overlay_ip     = string
  })
  default = {
    name           = "openstack-compute"
    memory         = 8192  # 8GB RAM
    vcpu           = 8     # 8 vCPU
    disk_size      = 21474836480
    management_ip  = "10.0.0.21"
    provider_ip    = "203.0.113.21"
    overlay_ip     = "192.168.1.21"
  }
}

variable "storage_config" {
  description = "Configuration du Storage Node (Block Storage - Cinder + Object Storage - Swift)"
  type = object({
    name         = string
    memory       = number
    vcpu         = number
    disk_size    = number
    cinder_size  = number
    swift_size   = number
    management_ip = string
  })
  default = {
    name         = "openstack-storage"
    memory       = 4096         # 4GB
    vcpu         = 2            # 2 vCPU
    disk_size    = 42949672960  # ~40GB
    cinder_size  = 53687091200  # ~50GB
    swift_size   = 53687091200  # ~50GB 
    management_ip = "10.0.0.31"
  }
}

variable "dns_servers" {
  description = "Serveurs DNS"
  type        = list(string)
  default     = ["8.8.8.8", "8.8.4.4"]
}

variable "ntp_servers" {
  description = "Serveurs NTP"
  type        = list(string)
  default     = [
    "0.ubuntu.pool.ntp.org",
    "1.ubuntu.pool.ntp.org",
    "2.ubuntu.pool.ntp.org",
    "3.ubuntu.pool.ntp.org"
  ]
}

variable "timezone" {
  description = "Timezone"
  type        = string
  default     = "UTC"
}