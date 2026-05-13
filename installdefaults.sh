#!/bin/bash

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
    echo "RUnning on Arch Linus"
    sudo pacman -S bat btop lsa nvim fastfetch fish zoxide ripgrep fd
fi

#Closing Message
echo "Default packages installed"
