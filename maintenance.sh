#!/bin/bash
#Maintenance script for Fedora Linux
# Save as ~/maintenance.sh and make executable

echo "Running system maintenance..."

# Update system
sudo dnf update -y --refresh && flatpak update -y

# Clean caches
sudo dnf clean all

# Clean old journal entries
sudo journalctl --vacuum-time=7d

# Run TRIM on SSD
sudo fstrim -v /

echo "Maintenance complete!"
