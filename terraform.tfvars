domain_name = "openstack.local"
management_network_cidr = "10.0.0.0/24"
provider_network_cidr   = "203.0.113.0/24"
# Changed overlay network to avoid conflict with br0 (192.168.1.0/24)
overlay_network_cidr    = "172.16.1.0/24"

dns_servers = ["8.8.8.8", "8.8.4.4"]
ntp_servers = [
  "0.ubuntu.pool.ntp.org",
  "1.ubuntu.pool.ntp.org",
  "2.ubuntu.pool.ntp.org",
  "3.ubuntu.pool.ntp.org"
]
timezone = "UTC"

controller_config = {
  name           = "openstack-controller"
  memory     = 6144          # 6GB RAM
  vcpu       = 5             # 5 vCPU
  disk_size  = 21474836480   # ~20GB
  management_ip  = "10.0.0.11"
  provider_ip    = "203.0.113.11"
  # Changed overlay IP to match new network range
  overlay_ip     = "172.16.1.11"
}

compute_config = {
  name           = "openstack-compute"
  memory         = 8192   # 8192 MB
  vcpu           = 8      #  8 vCPU
  disk_size      = 21474836480 
  management_ip  = "10.0.0.21"
  provider_ip    = "203.0.113.21"
  # Changed overlay IP to match new network range
  overlay_ip     = "172.16.1.21"
}

storage_config = {
  name         = "openstack-storage"
  memory       = 4096         # 4GB
  vcpu         = 2            # 2 vCPU
  disk_size    = 42949672960  # ~40GB
  cinder_size  = 53687091200  # ~50GB
  swift_size   = 53687091200  # ~50GB
  management_ip = "10.0.0.31"
}
