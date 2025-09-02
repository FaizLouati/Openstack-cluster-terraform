#!/bin/bash

# Script d'installation des prérequis pour OpenStack avec Terraform et KVM
# À exécuter avec sudo ou en tant que root

set -e  # Arrête le script en cas d'erreur

echo "=== Mise à jour du système ==="
apt update && apt upgrade -y

echo "=== Installation des outils de base ==="
apt install -y curl wget git unzip cloud-image-utils qemu-utils

echo "=== Installation de KVM/QEMU/libvirt ==="
apt install -y qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virtinst cpu-checker virt-manager libvirt-dev

echo "=== Vérification de la virtualisation ==="
if ! kvm-ok; then
    echo "ERREUR: La virtualisation KVM n'est pas disponible"
    exit 1
fi

echo "=== Configuration des groupes utilisateur ==="
usermod -aG libvirt $(whoami)
usermod -aG kvm $(whoami)

echo "=== Installation de Terraform ==="
TERRAFORM_VERSION="1.5.7"
wget https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip -O /tmp/terraform.zip
unzip /tmp/terraform.zip -d /tmp
mv /tmp/terraform /usr/local/bin/
rm /tmp/terraform.zip

echo "=== Installation du provider Libvirt pour Terraform ==="
mkdir -p ~/.terraform.d/plugins/registry.terraform.io/dmacvicar/libvirt/0.7.1/linux_amd64
wget https://github.com/dmacvicar/terraform-provider-libvirt/releases/download/v0.7.1/terraform-provider-libvirt_0.7.1_linux_amd64.zip -O /tmp/libvirt-provider.zip
unzip /tmp/libvirt-provider.zip -d /tmp
mv /tmp/terraform-provider-libvirt* ~/.terraform.d/plugins/registry.terraform.io/dmacvicar/libvirt/0.7.1/linux_amd64/
rm /tmp/libvirt-provider.zip

echo "Provider libvirt installé avec succès dans:"
echo "~/.terraform.d/plugins/registry.terraform.io/dmacvicar/libvirt/0.7.1/linux_amd64/"

echo "=== Configuration du réseau libvirt ==="
virsh net-start default || true
virsh net-autostart default || true

echo "=== Préparation du pool de stockage ==="
mkdir -p /var/lib/libvirt/images/openstack
chown -R $(whoami):$(whoami) /var/lib/libvirt/images/openstack

echo "=== Activation de la virtualisation imbriquée ==="
if grep -q "Intel" /proc/cpuinfo; then
    echo "options kvm-intel nested=1" > /etc/modprobe.d/kvm-intel.conf
    modprobe -r kvm_intel
    modprobe kvm_intel
elif grep -q "AMD" /proc/cpuinfo; then
    echo "options kvm-amd nested=1" > /etc/modprobe.d/kvm-amd.conf
    modprobe -r kvm_amd
    modprobe kvm_amd
fi

echo "=== Vérifications finales ==="
echo "KVM status:"
virsh list --all || true

echo "Terraform version:"
terraform version

echo "Virtualisation imbriquée:"
cat /sys/module/kvm_intel/parameters/nested || cat /sys/module/kvm_amd/parameters/nested || echo "Non disponible"

echo "=== Installation terminée avec succès ==="
