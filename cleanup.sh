#!/bin/bash
# Script de nettoyage complet pour OpenStack avec Terraform et libvirt

echo "=== Début du nettoyage complet ==="

# 1. Arrêt et suppression des domaines (VMs)
echo "Suppression des VMs..."
for vm in $(sudo virsh list --all --name | grep -E 'openstack-(controller|compute|storage)'); do
    echo "Suppression de $vm"
    sudo virsh destroy $vm 2>/dev/null          # Force l'arrêt si nécessaire
    sudo virsh undefine $vm --remove-all-storage  # Supprime complètement la définition
done

# 2. Suppression du réseau
echo "Suppression du réseau openstack-internal..."
sudo virsh net-destroy openstack-internal 2>/dev/null
sudo virsh net-undefine openstack-internal 2>/dev/null

# 3. Suppression du pool de stockage
echo "Suppression du pool openstack-pool..."
sudo virsh pool-destroy openstack-pool 2>/dev/null
sudo virsh pool-undefine openstack-pool 2>/dev/null

# 4. Nettoyage des fichiers résiduels
echo "Nettoyage des fichiers..."
sudo rm -rf /var/lib/libvirt/images/openstack/*

# 5. Nettoyage des données Terraform
echo "Nettoyage des fichiers Terraform..."
rm -rf \
    .terraform \
    .terraform.lock.hcl \
    terraform.tfstate \
    terraform.tfstate.backup 
    

# 6. Redémarrage des services
echo "Redémarrage de libvirtd..."
sudo systemctl restart libvirtd

# 7. Vérification finale
echo ""
echo "=== Vérification finale ==="
echo "VMs restantes:"
virsh list --all
echo ""
echo "Réseaux restants:"
virsh net-list --all
echo ""
echo "Pools restants:"
virsh pool-list --all
echo ""
echo "Fichiers dans /var/lib/libvirt/images/openstack/:"
ls -la /var/lib/libvirt/images/openstack/ 2>/dev/null || echo "Le répertoire n'existe plus"

echo ""
echo "=== Nettoyage complet terminé avec succès ==="
