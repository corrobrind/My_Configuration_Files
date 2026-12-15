#!/usr/bin/env bash
set -euo pipefail

#set working directories
BASE_DIR="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
CONFIG_DIR="$HOME/.config"
FISH_CONFIG_DIR="$CONFIG_DIR/fish"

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

# Copy dot files to their appropriate locations.
cp -r "$BASE_DIR/fastfetch" "$CONFIG_DIR/"
cp -r "$BASE_DIR/kitty" "$CONFIG_DIR/"

sudo cp -r "$BASE_DIR/Wallpapers/Anime" /usr/share/wallpapers/
sudo cp -r "$BASE_DIR/Wallpapers/Painted Landscapes" /usr/share/wallpapers/
sudo cp -r "$BASE_DIR/Wallpapers/Video Games" /usr/share/wallpapers/
sudo cp "$BASE_DIR/Account Avatars/avatar.png" /var/lib/AccountsService/icons/corey.png

cp "$BASE_DIR/starship_bash.toml" "$CONFIG_DIR/"
cp "$BASE_DIR/starship_fish.toml" "$CONFIG_DIR/"
cp "$BASE_DIR/tmux.conf" "$HOME/.tmux.conf"
cp "$BASE_DIR/kglobalshortcutsrc" "$CONFIG_DIR/kglobalshortcutsrc"
cp "$BASE_DIR/default-wifi-powersave-on.conf" "/etc/NetworkManager/conf.d"

#installs required packages and deploys configuration files determined by distro choice
case "$DISTRO" in
    ubuntu)
        echo "Running Ubuntu specific commands"
        sudo apt update
        sudo apt install -y fish kitty fastfetch btop lsd qtpass bat zoxide tealdeer tmux starship asciiquarium nyancat
	mkdir -p ~/.local/bin
        curl -L https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py -o ~/.local/bin/unimatrix
        chmod a+rx ~/.local/bin/unimatrix
        tldr --update || true
	zoxide init bash
	zoxide init fish

        while true; do
            read -p "Do you want to copy configuration files for fish and bash (yes/no)? " yn
            case "${yn,,}" in
                yes)
                    cp "$BASE_DIR/config_ubuntu.fish" "$FISH_CONFIG_DIR/config.fish"
                    cp "$BASE_DIR/bashrc_ubuntu" "$HOME/.bashrc"
                    break
                    ;;
                no)
                    echo "Exiting the script."
                    exit 0
                    ;;
                *)
                    echo "Invalid response. Please enter yes or no."
                    ;;
            esac
        done
        ;;

    arch)
        echo "Running Arch Linux specific commands"
        cp "$BASE_DIR/config_arch.fish" "$FISH_CONFIG_DIR/config.fish"
        cp "$BASE_DIR/bashrc_arch" "$HOME/.bashrc"
        sudo pacman -Syu --noconfirm
        sudo pacman -S --noconfirm fish kitty lsd qtpass fastfetch btop bat zoxide starship tmux tealdeer asciiquarium nyancat python3 pipx ttf-firacode-nerd
	mkdir -p ~/.local/bin
        curl -L https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py -o ~/.local/bin/unimatrix
        chmod a+rx ~/.local/bin/unimatrix
        tldr --update || true
	zoxide init bash
	zoxide init fish
	pipx install konsave
	fc-cache -fv
        ;;

    fedora)
        echo "Running Fedora specific commands"
        cp "$BASE_DIR/config_fedora.fish" "$FISH_CONFIG_DIR/config.fish"
        cp "$BASE_DIR/bashrc_fedora" "$HOME/.bashrc"
        sudo cp -r "$BASE_DIR/dnf.conf" /etc/dnf/dnf.conf
        sudo dnf upgrade -y
        sudo dnf copr enable -y atim/starship
	sudo dnf copr enable aquacash5/nerd-fonts
        sudo dnf install -y fish lsd qtpass kitty fastfetch btop bat zoxide tldr tmux starship asciiquarium nyancat python3 pipx fira-code-nerd-fonts
        tldr --update || true
	zoxide init bash
	zoxide init fish
	pipx install konsave
	mkdir -p ~/.local/bin
        curl -L https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py -o ~/.local/bin/unimatrix
        chmod a+rx ~/.local/bin/unimatrix
        ;;

    *)
        echo "Unknown distribution"
        exit 1
        ;;

	 opensuse)
        echo "Running Opensuse specific commands"
        cp "$BASE_DIR/config_opensuse.fish" "$FISH_CONFIG_DIR/config.fish"
        cp "$BASE_DIR/bashrc_opensuse" "$HOME/.bashrc"
        sudo zypper update
        sudo zypper --non-interactive install fish kitty lsd qtpass fastfetch btop bat zoxide starship tmux tealdeer asciiquarium nyancat python3 pipx
	sudo zypper install opi
opi nerd-fonts-firacode
	mkdir -p ~/.local/bin
        curl -L https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py -o ~/.local/bin/unimatrix
        chmod a+rx ~/.local/bin/unimatrix
        tldr --update || true
	zoxide init bash
	zoxide init fish
	pipx install konsave
	fc-cache -fv
        ;;

esac


