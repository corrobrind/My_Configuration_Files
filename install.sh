#!/usr/bin/env bash
set -euo pipefail

#set working directories
BASE_DIR="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
CONFIG_DIR="$HOME/.config"
FISH_CONFIG_DIR="$CONFIG_DIR/fish"
LOCAL_BIN_DIR="$HOME/.local/bin"
INSTALL_BASH=true
INSTALL_FISH=false
INSTALL_XONSH=false
INSTALL_ZSH=false
SELECTED_SHELLS=()
SHELL_PACKAGES=()
DEFAULT_SHELL=""
COPY_SHELL_CONFIGS=false

setup_shared_tools() {
    mkdir -p "$LOCAL_BIN_DIR"
    curl --fail --location --retry 3 \
        https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py \
        --output "$LOCAL_BIN_DIR/unimatrix"
    chmod 0755 "$LOCAL_BIN_DIR/unimatrix"

    tldr --update 2>/dev/null || true
}

select_shells() {
    local selection
    local invalid
    local select_all
    local select_none
    local shell
    local -a requested

    while true; do
        read -r -p "Which additional shells do you want to install? Enter fish, xonsh, and/or zsh (or all/none): " selection
        selection="${selection,,}"
        selection="${selection//,/ }"
        if [[ ! "$selection" =~ [^[:space:]] ]]; then
            echo "Enter at least one shell, all, or none." >&2
            continue
        fi
        requested=()
        read -r -a requested <<< "$selection"

        INSTALL_FISH=false
        INSTALL_XONSH=false
        INSTALL_ZSH=false
        invalid=false
        select_all=false
        select_none=false

        for shell in "${requested[@]}"; do
            case "$shell" in
                fish) INSTALL_FISH=true ;;
                xonsh) INSTALL_XONSH=true ;;
                zsh) INSTALL_ZSH=true ;;
                all) select_all=true ;;
                none) select_none=true ;;
                *)
                    echo "Unknown shell: $shell" >&2
                    invalid=true
                    break
                    ;;
            esac
        done

        if [[ "$invalid" == true ]]; then
            continue
        fi

        if [[ "$select_all" == true && "$select_none" == true ]] ||
            [[ "$select_none" == true && "${#requested[@]}" -ne 1 ]]; then
            echo "Enter either all, none, or a list of shells." >&2
            continue
        fi

        if [[ "$select_all" == true ]]; then
            INSTALL_FISH=true
            INSTALL_XONSH=true
            INSTALL_ZSH=true
        fi

        SELECTED_SHELLS=(bash)
        SHELL_PACKAGES=(bash)
        if [[ "$INSTALL_FISH" == true ]]; then
            SELECTED_SHELLS+=(fish)
            SHELL_PACKAGES+=(fish)
        fi
        if [[ "$INSTALL_XONSH" == true ]]; then
            SELECTED_SHELLS+=(xonsh)
            SHELL_PACKAGES+=(xonsh)
        fi
        if [[ "$INSTALL_ZSH" == true ]]; then
            SELECTED_SHELLS+=(zsh)
            SHELL_PACKAGES+=(zsh)
        fi
        break
    done
}

select_default_shell() {
    local selection
    local shell

    while true; do
        read -r -p "Which selected shell should Kitty use by default (${SELECTED_SHELLS[*]})? " selection
        selection="${selection,,}"

        for shell in "${SELECTED_SHELLS[@]}"; do
            if [[ "$selection" == "$shell" ]]; then
                DEFAULT_SHELL="$shell"
                return
            fi
        done

        echo "Choose one of the selected shells: ${SELECTED_SHELLS[*]}." >&2
    done
}

select_shell_config_copy() {
    local answer

    while true; do
        read -r -p "Do you want to copy configuration files for selected shells (${SELECTED_SHELLS[*]}) (y/yes or n/no)? " answer
        case "${answer,,}" in
            y|yes)
                COPY_SHELL_CONFIGS=true
                return
                ;;
            n|no)
                COPY_SHELL_CONFIGS=false
                return
                ;;
            *)
                echo "Invalid response. Please enter y/yes or n/no." >&2
                ;;
        esac
    done
}

add_shell_config_packages() {
    if [[ "$COPY_SHELL_CONFIGS" != true ]]; then
        return
    fi

    packages+=(bash-completion)
    if [[ "$INSTALL_ZSH" == true ]]; then
        case "$DISTRO" in
            ubuntu|arch|fedora)
                packages+=(zsh-autosuggestions zsh-syntax-highlighting)
                ;;
        esac
    fi
}

copy_distro_configs() {
    local fish_config="$1"
    local bash_config="$2"
    local xonsh_config="$3"
    local zsh_config="$4"

    if [[ "$COPY_SHELL_CONFIGS" != true ]]; then
        echo "Skipping shell configuration files."
        return
    fi

    if [[ "$INSTALL_FISH" == true ]]; then
        cp "$BASE_DIR/$fish_config" "$FISH_CONFIG_DIR/config.fish"
    fi
    if [[ "$INSTALL_BASH" == true ]]; then
        cp "$BASE_DIR/$bash_config" "$HOME/.bashrc"
    fi
    if [[ "$INSTALL_XONSH" == true ]]; then
        cp "$BASE_DIR/$xonsh_config" "$HOME/.xonshrc"
        xonsh -c 'xpip install xontrib-prompt-starship'
    fi
    if [[ "$INSTALL_ZSH" == true ]]; then
        cp "$BASE_DIR/$zsh_config" "$HOME/.zshrc"
    fi
}

copy_starship_configs() {
    local selected_configs=""

    if [[ "$INSTALL_BASH" == true ]]; then
        selected_configs="Bash"
    fi
    if [[ "$INSTALL_FISH" == true ]]; then
        if [[ -n "$selected_configs" ]]; then
            selected_configs+=", "
        fi
        selected_configs+="Fish"
    fi
    if [[ -z "$selected_configs" ]]; then
        echo "Skipping Starship TOML files; Bash and Fish were not selected."
        return
    fi

    while true; do
        read -r -p "Do you want to copy the Starship TOML files for selected shells ($selected_configs) (y/yes or n/no)? " yn
        case "${yn,,}" in
            y|yes)
                if [[ "$INSTALL_BASH" == true ]]; then
                    cp "$BASE_DIR/starship_bash.toml" "$CONFIG_DIR/"
                fi
                if [[ "$INSTALL_FISH" == true ]]; then
                    cp "$BASE_DIR/starship_fish.toml" "$CONFIG_DIR/"
                fi
                break
                ;;
            n|no)
                echo "Skipping Starship configuration TOML files."
                break
                ;;
            *)
                echo "Invalid response. Please enter y/yes or n/no."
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

select_shells
select_default_shell
select_shell_config_copy

#creates shell configuration, wallpaper directories and account icon directories
mkdir -p "$CONFIG_DIR"
if [[ "$INSTALL_FISH" == true ]]; then
    mkdir -p "$FISH_CONFIG_DIR"
fi
sudo mkdir -p /usr/share/wallpapers /var/lib/AccountsService/icons
sudo mkdir -p /etc/NetworkManager/conf.d

# Copy dot files to their appropriate locations.
cp -r "$BASE_DIR/fastfetch" "$CONFIG_DIR/"
cp -r "$BASE_DIR/kitty" "$CONFIG_DIR/"
sed -i -E "s|^[[:space:]]*shell[[:space:]].*|shell $DEFAULT_SHELL|" "$CONFIG_DIR/kitty/kitty.conf"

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
        steam_package=steam
        if apt-cache policy steam-installer | grep -q 'Candidate: [^()]'; then
            steam_package=steam-installer
        fi
        packages=(kitty fastfetch btop lsd qtpass bat zoxide tealdeer tmux starship asciiquarium nyancat python3 pipx curl "$steam_package")
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo apt install -y --no-install-recommends "${packages[@]}"
        setup_shared_tools
        copy_distro_configs "config_ubuntu.fish" "bashrc_ubuntu" "xonshrc_ubuntu" "zshrc_ubuntu"
        ;;

    arch)
        echo "Running Arch Linux specific commands"
        packages=(kitty lsd qtpass fastfetch btop bat zoxide starship tmux tealdeer asciiquarium nyancat python python-pipx curl ttf-firacode-nerd steam)
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo pacman -Syu --needed --noconfirm "${packages[@]}"
        setup_shared_tools
        copy_distro_configs "config_arch.fish" "bashrc_arch" "xonshrc_arch" "zshrc_arch"
        fc-cache -fv
        ;;

    fedora)
        echo "Running Fedora specific commands"
        sudo cp -r "$BASE_DIR/dnf.conf" /etc/dnf/dnf.conf
        sudo dnf upgrade -y
        sudo dnf copr enable -y atim/starship
        sudo dnf copr enable -y aquacash5/nerd-fonts
        sudo dnf install -y \
            "https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
            "https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"
        packages=(rust-lsd qtpass kitty fastfetch btop bat rust-zoxide rust-tealdeer tmux starship asciiquarium nyancat python3 pipx curl fira-code-nerd-fonts steam)
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo dnf install -y "${packages[@]}"
        setup_shared_tools
        copy_distro_configs "config_fedora.fish" "bashrc_fedora" "xonshrc_fedora" "zshrc_fedora"
        fc-cache -fv
        ;;

    opensuse)
        echo "Running Opensuse specific commands"
        sudo zypper --non-interactive --gpg-auto-import-keys refresh
        sudo zypper --non-interactive update
        packages=(kitty lsd qtpass fastfetch btop bat zoxide starship tmux tealdeer nyancat python3 python-pipx curl opi steam)
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo zypper --non-interactive install "${packages[@]}"
        opi -n nerd-fonts-firacode
        setup_shared_tools
        copy_distro_configs "config_opensuse.fish" "bashrc_opensuse" "xonshrc_opensuse" "zshrc_opensuse"
        fc-cache -fv
        ;;

    *)
        echo "Unknown distribution"
        exit 1
        ;;

esac


