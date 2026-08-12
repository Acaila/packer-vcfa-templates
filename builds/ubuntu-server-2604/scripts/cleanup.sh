#!/bin/bash
set -euo pipefail

echo "=========================================="
echo "==> Starting Ubuntu Cleanup & Sanitization"
echo "=========================================="

export DEBIAN_FRONTEND=noninteractive

echo "==> Stopping logging services..."
sudo systemctl stop rsyslog || true

echo "==> Cleaning package manager cache..."
sudo apt-get autoremove --purge -y
sudo apt-get clean
sudo rm -rf /var/lib/apt/lists/*

echo "==> Resetting Cloud-Init state..."
# Ensures cloud-init runs fresh on cloned VMs
sudo cloud-init clean --logs --seed

echo "==> Resetting Machine ID..."
# Crucial: Ensures cloned VMs receive unique DHCP IP addresses and IDs
sudo truncate -s 0 /etc/machine-id
sudo rm -f /var/lib/dbus/machine-id
sudo ln -s /etc/machine-id /var/lib/dbus/machine-id

echo "==> Removing unique SSH Host Keys..."
# Regenerated automatically on first boot of a deployed instance
sudo rm -f /etc/ssh/ssh_host_*

echo "==> Clearing DHCP leases and network state..."
sudo rm -f /var/lib/dhcp/* /var/lib/dhcp3/* /var/lib/NetworkManager/*

echo "==> Truncating log files..."
sudo find /var/log -type f -exec truncate -s 0 {} \;
sudo rm -rf /var/log/*.gz /var/log/*.[0-9] /var/log/*-????????

echo "==> Cleaning temporary files & shell histories..."
build_home="/home/${BUILD_USERNAME:-packer}"
sudo rm -rf /tmp/* /var/tmp/*
sudo rm -f /root/.bash_history "${build_home}/.bash_history"
sudo rm -rf /root/.ssh "${build_home}/.ssh/authorized_keys"

echo "==> Zeroing out free disk space (Shrinks OVF export size)..."
# Fills unused space with zeros so thin-provisioned/OVF compression works effectively
sudo dd if=/dev/zero of=/EMPTY bs=1M status=none || true
sudo rm -f /EMPTY

# Sync disk to ensure all zero blocks are committed
sync

echo "=========================================="
echo "==> OS Sanitization Complete! Ready for OVF Export."
echo "=========================================="
