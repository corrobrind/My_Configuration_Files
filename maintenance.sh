#!/usr/bin/env bash
set -euo pipefail

DEFAULT_DISTRO=""
DISTRO="${1:-$DEFAULT_DISTRO}"

if [[ -z "$DISTRO" ]]; then
    echo "Usage: $0 <ubuntu|arch|fedora|opensuse>" >&2
    exit 1
fi

echo "Running $DISTRO system maintenance..."

case "$DISTRO" in
    ubuntu)
        sudo apt update
        sudo apt full-upgrade -y
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update -y
        fi
        sudo apt autoremove --purge -y
        sudo apt clean
        ;;
    arch)
        sudo pacman -Syu --noconfirm
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update -y
        fi
        sudo pacman -Sc --noconfirm
        ;;
    fedora)
        sudo dnf upgrade -y --refresh
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update -y
        fi
        sudo dnf clean all
        ;;
    opensuse)
        sudo zypper --non-interactive refresh
        sudo zypper --non-interactive dup
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update -y
        fi
        sudo zypper clean --all
        ;;
    *)
        echo "Unknown distribution: $DISTRO" >&2
        exit 1
        ;;
esac

sudo journalctl --vacuum-time=7d
sudo fstrim -v /

echo "Maintenance complete!"
