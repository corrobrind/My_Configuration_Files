#!/usr/bin/env bash
set -euo pipefail

#set working directories
BASE_DIR="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
CONFIG_DIR="$HOME/.config"
FISH_CONFIG_DIR="$CONFIG_DIR/fish"
LOCAL_BIN_DIR="$HOME/.local/bin"

setup_shared_tools() {
    mkdir -p "$LOCAL_BIN_DIR"
    curl --fail --location --retry 3 \
        https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py \
        --output "$LOCAL_BIN_DIR/unimatrix"
    chmod 0755 "$LOCAL_BIN_DIR/unimatrix"

    tldr --update 2>/dev/null || true

    if command -v plasmashell >/dev/null 2>&1; then
        pipx install konsave 2>/dev/null || pipx upgrade konsave
    else
        echo "KDE Plasma is not installed; skipping Konsave."
    fi
}

copy_distro_configs() {
    local fish_config="$1"
    local bash_config="$2"

    while true; do
        read -r -p "Do you want to copy configuration files for fish and bash (yes/no)? " yn
        case "${yn,,}" in
            yes)
                cp "$BASE_DIR/$fish_config" "$FISH_CONFIG_DIR/config.fish"
                cp "$BASE_DIR/$bash_config" "$HOME/.bashrc"
                break
                ;;
            no)
                echo "Skipping bash and fish configuration files."
                break
                ;;
            *)
                echo "Invalid response. Please enter yes or no."
                ;;
        esac
    done
}

copy_starship_configs() {
    while true; do
        read -r -p "Do you want to copy the Starship configuration TOML files (yes/no)? " yn
        case "${yn,,}" in
            yes)
                cp "$BASE_DIR/starship_bash.toml" "$CONFIG_DIR/"
                cp "$BASE_DIR/starship_fish.toml" "$CONFIG_DIR/"
                break
                ;;
            no)
                echo "Skipping Starship configuration TOML files."
                break
                ;;
            *)
                echo "Invalid response. Please enter yes or no."
                ;;
        esac
    done
}

#prompts user to declare which linux distro is being used
read -r -p "Enter your Linux distro (ubuntu/arch/fedora/opensuse): " DISTRO
DISTRO="${DISTRO,,}"

case "$DISTRO" in
    ubuntu|arch|fedora|opensuse) ;;
    *)
        echo "Unknown distribution: $DISTRO" >&2
        exit 1
        ;;
esac

#creates fish shell, wallpaper directories and account icon directories
mkdir -p "$CONFIG_DIR" "$FISH_CONFIG_DIR"
sudo mkdir -p /usr/share/wallpapers /var/lib/AccountsService/icons
sudo mkdir -p /etc/NetworkManager/conf.d

# Copy dot files to their appropriate locations.
cp -r "$BASE_DIR/fastfetch" "$CONFIG_DIR/"
cp -r "$BASE_DIR/kitty" "$CONFIG_DIR/"

sudo cp -r "$BASE_DIR/Wallpapers/Anime" /usr/share/wallpapers/
sudo cp -r "$BASE_DIR/Wallpapers/Painted Landscapes" /usr/share/wallpapers/
sudo cp -r "$BASE_DIR/Wallpapers/Video Games" /usr/share/wallpapers/
sudo cp "$BASE_DIR/Account Avatars/avatar.png" /var/lib/AccountsService/icons/corey.png

cp "$BASE_DIR/tmux.conf" "$HOME/.tmux.conf"
cp "$BASE_DIR/kglobalshortcutsrc" "$CONFIG_DIR/kglobalshortcutsrc"
sudo cp "$BASE_DIR/default-wifi-powersave-on.conf" "/etc/NetworkManager/conf.d/default-wifi-powersave-on.conf"
copy_starship_configs

#installs required packages and deploys configuration files determined by distro choice
case "$DISTRO" in
    ubuntu)
        echo "Running Ubuntu specific commands"
        sudo apt update
        sudo apt install -y --no-install-recommends fish kitty fastfetch btop lsd qtpass bat zoxide tealdeer tmux starship asciiquarium nyancat python3 pipx curl
        setup_shared_tools
        copy_distro_configs "config_ubuntu.fish" "bashrc_ubuntu"
        ;;

    arch)
        echo "Running Arch Linux specific commands"
        sudo pacman -Syu --needed --noconfirm fish kitty lsd qtpass fastfetch btop bat zoxide starship tmux tealdeer asciiquarium nyancat python3 pipx curl ttf-firacode-nerd
        setup_shared_tools
        copy_distro_configs "config_arch.fish" "bashrc_arch"
        fc-cache -fv
        ;;

    fedora)
        echo "Running Fedora specific commands"
        sudo cp -r "$BASE_DIR/dnf.conf" /etc/dnf/dnf.conf
        sudo dnf upgrade -y
        sudo dnf copr enable -y atim/starship
        sudo dnf copr enable -y aquacash5/nerd-fonts
        sudo dnf install -y fish lsd qtpass kitty fastfetch btop bat zoxide tldr tmux starship asciiquarium nyancat python3 pipx curl fira-code-nerd-fonts
        setup_shared_tools
        copy_distro_configs "config_fedora.fish" "bashrc_fedora"
        fc-cache -fv
        ;;

    opensuse)
        echo "Running Opensuse specific commands"
        sudo zypper --non-interactive --gpg-auto-import-keys refresh
        sudo zypper --non-interactive update
        sudo zypper --non-interactive install fish kitty lsd qtpass fastfetch btop bat zoxide starship tmux tealdeer asciiquarium nyancat python3 pipx curl opi
        opi -n nerd-fonts-firacode
        setup_shared_tools
        copy_distro_configs "config_opensuse.fish" "bashrc_opensuse"
        fc-cache -fv
        ;;

    *)
        echo "Unknown distribution"
        exit 1
        ;;

esac


