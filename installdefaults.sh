#!/bin/bash

# Detect distro ID
source /etc/os-release
DISTRO_ID=$ID

# Source the os-release file
if [[ -r /etc/os-release ]]; then
    . /etc/os-release
    DISTRO="$NAME"
    VERSION="$VERSION_ID"
else
    # Fallback for older systems
    DISTRO=$(grep 'PRETTY_NAME' /etc/lsb-release 2>/dev/null | cut -d= -f2 | tr -d '"')
fi

# Install packages
echo "Detected: $DISTRO (Version: $VERSION)"

if [[ "$ID" == "ubuntu" ]]; then
    echo "Running on Ubuntu"
    sudo apt update && sudo apt install bat btop lsa nvim fastfetch fish zoxide ripgrep fd
elif [[ "$ID == "mint" ]] then
    echo "Running on Linux Mint"
    sudo apt update && sudo apt install bat btop lsa nvim fastfetch fish zoxide ripgrep fd
elif [[ "$ID" == "centos" || "$ID" == "rhel" ]]; then
    echo "Running on CentOS/RHEL"
    sudo dnf install bat btop lsa nvim fastfetch fish zoxide ripgrep fd
elif [[ "$ID == "fedora" ]]; then
    echo "Running on Fedora Linux"
    sudo dnf install bat btop lsa nvim fastfetch fish zoxide ripgrep fd
elif [[ "$ID" == "debian" ]]; then
    echo "Running on Debian"
    sudo apt update && sudo apt install bat btop lsa nvim fastfetch fish zoxide ripgrep fd
elif [[ "$ID" == "arch" ]]; then
    echo "RUnning on Arch Linux"
    sudo pacman -S bat btop lsa nvim fastfetch fish zoxide ripgrep fd
fi

#Closing Message
echo "Default packages installed"

# Conditional replacement based on distro
if [[ "$DISTRO_ID" == "ubuntu" || "$DISTRO_ID" == "mint" ]]; then
    # Ubuntu/Mint specific change
    sed -i 's/alias syu="sudo paru -Syy && flatpak update"/sudo apt update && sudo apt upgrade'/~/.config/fish/config.fish
elif [[ "$DISTRO_ID" == "fedora" || "$DISTRO_ID" == "centos" ]]; then
    # Fedora/RHEL specific change
    sed -i 's/alias syu="sudo paru -Syy && flatpak update"/sudo dnf upgrade && flatpak update' /~/.config/fish/config.fish
else
    echo "Unsupported distribution: $DISTRO_ID"
    exit 1
fi
