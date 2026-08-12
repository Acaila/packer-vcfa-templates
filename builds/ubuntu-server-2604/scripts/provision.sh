#!/bin/bash
set -euo pipefail

echo "=========================================="
echo "==> Starting Ubuntu SOE Provisioning..."
echo "=========================================="

echo "==> Updating system packages..."
sudo DEBIAN_FRONTEND=noninteractive apt-get update -y
sudo DEBIAN_FRONTEND=noninteractive apt-get dist-upgrade -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold"

echo "==> Installing baseline enterprise utilities..."
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    open-vm-tools \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

echo "==> Enabling VMware Guest Agent..."
sudo systemctl enable --now open-vm-tools

echo "==> Applying baseline SSH configuration..."
# Disable root login over SSH for security compliance
sudo sed -i 's/^#*PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config

echo "==> Base Provisioning Complete!"
