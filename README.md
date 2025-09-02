Déploiement d’un cluster OpenStack avec Terraform & Libvirt
📖 Description

Ce projet permet de déployer un cluster OpenStack (3 nœuds : controller, compute, storage) en utilisant Terraform et le provider libvirt sur une machine hôte avec KVM/QEMU.

Controller Node : services principaux OpenStack (Keystone, Glance, Neutron, Nova, Horizon, etc.)

Compute Node : exécution des instances VM

Storage Node : services de stockage (Cinder pour block storage et Swift pour object storage)

🏗️ Pré-requis

Ubuntu 22.04 avec support KVM activé (VT-x/AMD-V dans le BIOS).

Droits root ou utilisateur avec sudo.

Connexion internet pour télécharger Terraform et les images cloud.

⚙️ Étape 1 – Gestion AppArmor (problème d’accès aux images)

Deux solutions possibles pour autoriser Libvirt à accéder aux images OpenStack :

✅ Solution 1 : Utiliser les répertoires autorisés par AppArmor
sudo mv /var/lib/libvirt/images/openstack/ubuntu-22.04-base.qcow2 /var/lib/libvirt/images/
sudo chown libvirt-qemu:libvirt-qemu /var/lib/libvirt/images/ubuntu-22.04-base.qcow2
sudo chmod 644 /var/lib/libvirt/images/ubuntu-22.04-base.qcow2

✅ Solution 2 : Modifier le profil AppArmor de libvirt
sudo nano /etc/apparmor.d/local/abstractions/libvirt-qemu


Ajouter :

/var/lib/libvirt/images/openstack/** rwk,
/var/lib/libvirt/images/openstack/ r,


Recharger AppArmor :

sudo systemctl reload apparmor
# ou
sudo apparmor_parser -r /etc/apparmor.d/usr.sbin.libvirtd

⚙️ Étape 2 – Installation des dépendances

Exécuter le script d’installation (si conservé) ou installer manuellement :

sudo apt update && sudo apt upgrade -y
sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virt-manager cloud-image-utils unzip git wget curl


Installer Terraform :

wget https://releases.hashicorp.com/terraform/1.5.7/terraform_1.5.7_linux_amd64.zip -O terraform.zip
unzip terraform.zip
sudo mv terraform /usr/local/bin/
terraform -v


Installer le provider libvirt :

mkdir -p ~/.terraform.d/plugins/registry.terraform.io/dmacvicar/libvirt/0.7.1/linux_amd64
wget https://github.com/dmacvicar/terraform-provider-libvirt/releases/download/v0.7.1/terraform-provider-libvirt_0.7.1_linux_amd64.zip -O libvirt-provider.zip
unzip libvirt-provider.zip
mv terraform-provider-libvirt* ~/.terraform.d/plugins/registry.terraform.io/dmacvicar/libvirt/0.7.1/linux_amd64/

⚙️ Étape 3 – Initialisation Terraform

Modifier les variables dans terraform.tfvars si nécessaire (IP, RAM, CPU, taille des disques).

Initialiser Terraform :

terraform init


Lancer le déploiement :

terraform apply -auto-approve

🔑 Étape 4 – Récupération de la clé SSH

La clé SSH est générée via ssh_key.tf. Pour l’afficher :

terraform output


Ou vérifier dans .terraform et l’utiliser pour se connecter aux nœuds.

🧹 Nettoyage complet

Pour détruire complètement le cluster :

./cleanup.sh


Ce script supprime :

Les VMs (controller, compute, storage).

Le réseau openstack-internal.

Le pool de stockage openstack-pool.

Les fichiers images et états Terraform.

📂 Structure du projet
.
├── cleanup.sh                  # Script de nettoyage
├── cloud-init-network-config.yaml  # Config réseau cloud-init
├── cloud-init-user-data.yaml       # Config utilisateur cloud-init
├── main.tf                     # Définition des ressources Terraform
├── output.tf                   # Sorties Terraform
├── ssh_key.tf                  # Génération des clés SSH
├── terraform.tfstate*          # État Terraform
├── terraform.tfvars            # Variables personnalisées
└── variables.tf                # Variables principales
