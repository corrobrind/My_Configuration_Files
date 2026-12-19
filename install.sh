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
TERMINAL=""
TERMINAL_PACKAGE=""

setup_shared_tools() {
    mkdir -p "$LOCAL_BIN_DIR"
    curl --fail --location --retry 3 \
        https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py \
        --output "$LOCAL_BIN_DIR/unimatrix"
    chmod 0755 "$LOCAL_BIN_DIR/unimatrix"

    tldr --update 2>/dev/null || true
}

install_firacode_nerd_font() {
    local font_dir="$HOME/.local/share/fonts"

    mkdir -p "$font_dir"
    (
        cd "$font_dir"
        curl --fail --location --retry 3 \
            https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.zip \
            --output FiraCode.zip
        unzip -o FiraCode.zip
        fc-cache -fv
    )
}

install_xonsh_xontribs() {
    if [[ "$INSTALL_XONSH" == true ]]; then
        xonsh --no-rc -c 'xpip install xontrib-prompt-starship'
    fi
}

checkbox_select() {
    local title="$1"
    local single=false
    local selection
    local token
    local index
    local matched
    local invalid
    local mark
    local i
    shift
    if [[ "${1:-}" == "--single" ]]; then
        single=true
        shift
    fi
    local -a options=("$@")
    local -a checked=()
    local -a requested=()
    local -a toggle_indices=()

    for i in "${!options[@]}"; do
        checked[i]=false
    done

    while true; do
        printf '\n%s\n' "$title"
        for i in "${!options[@]}"; do
            mark=" "
            if [[ "${checked[$i]}" == true ]]; then
                mark=x
            fi
            printf '  %d. [%s] %s\n' "$((i + 1))" "$mark" "${options[$i]}"
        done

        if [[ "$single" == true ]]; then
            read -r -p "Choose one option by number or name; press Enter to finish: " selection
        else
            read -r -p "Toggle by number or name; use all/none, or press Enter to finish: " selection
        fi
        selection="${selection,,}"
        if [[ -z "$selection" || "$selection" == done ]]; then
            break
        fi

        if [[ "$single" == true ]]; then
            if [[ "$selection" == all || "$selection" == none ]]; then
                echo "Choose exactly one option." >&2
                continue
            fi
        else
            case "$selection" in
                all)
                    for i in "${!options[@]}"; do
                        checked[i]=true
                    done
                    continue
                    ;;
                none)
                    for i in "${!options[@]}"; do
                        checked[i]=false
                    done
                    continue
                    ;;
            esac
        fi

        selection="${selection//,/ }"
        requested=()
        read -r -a requested <<< "$selection"
        if [[ "$single" == true && "${#requested[@]}" -ne 1 ]]; then
            echo "Choose exactly one option." >&2
            continue
        fi

        toggle_indices=()
        invalid=false

        for token in "${requested[@]}"; do
            matched=false
            for i in "${!options[@]}"; do
                if [[ "$token" == "$((i + 1))" || "$token" == "${options[$i]}" ]]; then
                    toggle_indices+=("$i")
                    matched=true
                    break
                fi
            done

            if [[ "$matched" != true ]]; then
                echo "Unknown option: $token" >&2
                invalid=true
            fi
        done

        if [[ "$invalid" == true ]]; then
            continue
        fi

        for index in "${toggle_indices[@]}"; do
            if [[ "$single" == true ]]; then
                for i in "${!options[@]}"; do
                    checked[i]=false
                done
                checked[index]=true
            else
                if [[ "${checked[$index]}" == true ]]; then
                    checked[index]=false
                else
                    checked[index]=true
                fi
            fi
        done
    done

    CHECKBOX_SELECTION=()
    for i in "${!options[@]}"; do
        if [[ "${checked[$i]}" == true ]]; then
            CHECKBOX_SELECTION+=("${options[$i]}")
        fi
    done
}

select_shells() {
    local shell

    checkbox_select "Select any additional shells:" fish xonsh zsh
    INSTALL_FISH=false
    INSTALL_XONSH=false
    INSTALL_ZSH=false
    SELECTED_SHELLS=(bash)
    SHELL_PACKAGES=(bash)

    for shell in "${CHECKBOX_SELECTION[@]}"; do
        case "$shell" in
            fish)
                INSTALL_FISH=true
                SELECTED_SHELLS+=(fish)
                SHELL_PACKAGES+=(fish)
                ;;
            xonsh)
                INSTALL_XONSH=true
                SELECTED_SHELLS+=(xonsh)
                SHELL_PACKAGES+=(xonsh)
                ;;
            zsh)
                INSTALL_ZSH=true
                SELECTED_SHELLS+=(zsh)
                SHELL_PACKAGES+=(zsh)
                ;;
        esac
    done
}

select_terminal() {
    local selection

    while true; do
        read -r -p "Which terminal should be installed and configured (kitty/alacritty; press Enter to skip)? " selection
        selection="${selection,,}"
        case "$selection" in
            "")
                echo "Skipping terminal installation and configuration."
                return
                ;;
            kitty|alacritty)
                TERMINAL="$selection"
                TERMINAL_PACKAGE="$selection"
                return
                ;;
            *)
                echo "Choose kitty or alacritty." >&2
                ;;
        esac
    done
}

select_default_shell() {
    local title="Choose the default shell:"

    if [[ -n "$TERMINAL" ]]; then
        title="Choose the default shell for $TERMINAL:"
    fi

    while true; do
        checkbox_select "$title" --single "${SELECTED_SHELLS[@]}"
        if ((${#CHECKBOX_SELECTION[@]} == 1)); then
            DEFAULT_SHELL="${CHECKBOX_SELECTION[0]}"
            return
        fi

        echo "Select default shell. (choose one)" >&2
    done
}

set_ini_value() {
    local file="$1"
    local section="$2"
    local key="$3"
    local value="$4"
    local temporary_file

    mkdir -p "$(dirname -- "$file")"
    [[ -f "$file" ]] || : > "$file"
    temporary_file="$(mktemp "$(dirname -- "$file")/.tmp.XXXXXX")"
    awk -v section="$section" -v key="$key" -v value="$value" '
        BEGIN { in_section = 0; section_found = 0; key_written = 0 }
        $0 == "[" section "]" {
            section_found = 1
            in_section = 1
            print
            next
        }
        /^\[/ {
            if (in_section && !key_written) {
                print key "=" value
                key_written = 1
            }
            in_section = 0
        }
        in_section && match($0, "^[[:space:]]*" key "[[:space:]]*=") {
            if (!key_written) {
                print key "=" value
                key_written = 1
            }
            next
        }
        { print }
        END {
            if (in_section && !key_written) {
                print key "=" value
                key_written = 1
            }
            if (!section_found) {
                if (NR > 0) print ""
                print "[" section "]"
                print key "=" value
            }
        }
    ' "$file" > "$temporary_file"
    mv "$temporary_file" "$file"
}

set_yaml_shell() {
    local file="$1"
    local temporary_file

    mkdir -p "$(dirname -- "$file")"
    [[ -f "$file" ]] || : > "$file"
    temporary_file="$(mktemp "$(dirname -- "$file")/.tmp.XXXXXX")"
    awk -v program="$DEFAULT_SHELL" '
        function write_shell_program() {
            print "  program: \"" program "\""
            program_written = 1
        }
        BEGIN { in_shell = 0; shell_found = 0; program_written = 0 }
        /^shell:[[:space:]]*$/ {
            if (in_shell && !program_written) write_shell_program()
            in_shell = 1
            shell_found = 1
            print
            next
        }
        /^shell:[[:space:]]*#/ {
            if (in_shell && !program_written) write_shell_program()
            in_shell = 1
            shell_found = 1
            print "shell:"
            next
        }
        /^shell:[[:space:]]*\{/ {
            line = $0
            if (line ~ /program[[:space:]]*:/) {
                sub(/program[[:space:]]*:[[:space:]]*[^,}]*/, "program: \"" program "\"", line)
            } else if (line ~ /\{[[:space:]]*\}/) {
                sub(/\{[[:space:]]*\}/, "{ program: \"" program "\" }", line)
            } else {
                sub(/\{[[:space:]]*/, "{ program: \"" program "\", ", line)
            }
            print line
            shell_found = 1
            in_shell = 0
            next
        }
        /^shell:[[:space:]]*[^[:space:]#]/ {
            print "shell:"
            write_shell_program()
            shell_found = 1
            in_shell = 0
            next
        }
        in_shell && /^[^[:space:]#][^:]*:/ {
            if (!program_written) write_shell_program()
            in_shell = 0
        }
        in_shell && /^[[:space:]]+program[[:space:]]*:/ {
            write_shell_program()
            next
        }
        { print }
        END {
            if (in_shell && !program_written) write_shell_program()
            if (!shell_found) {
                if (NR > 0) print ""
                print "shell:"
                write_shell_program()
            }
        }
    ' "$file" > "$temporary_file"
    mv "$temporary_file" "$file"
}

configure_alacritty() {
    local alacritty_config_dir="$CONFIG_DIR/alacritty"

    if [[ "$TERMINAL" != alacritty ]]; then
        return
    fi

    if [[ -f "$alacritty_config_dir/alacritty.toml" ]]; then
        set_ini_value "$alacritty_config_dir/alacritty.toml" "shell" "program" "\"$DEFAULT_SHELL\""
    elif [[ -f "$alacritty_config_dir/alacritty.yml" ]]; then
        set_yaml_shell "$alacritty_config_dir/alacritty.yml"
    elif [[ -f "$alacritty_config_dir/alacritty.yaml" ]]; then
        set_yaml_shell "$alacritty_config_dir/alacritty.yaml"
    else
        set_ini_value "$alacritty_config_dir/alacritty.toml" "shell" "program" "\"$DEFAULT_SHELL\""
    fi
}

copy_fastfetch_config() {
    local fastfetch_config="$CONFIG_DIR/fastfetch/config.jsonc"

    mkdir -p "$CONFIG_DIR/fastfetch"
    cp "$BASE_DIR/fastfetch/config.jsonc" "$fastfetch_config"
    mkdir -p "$CONFIG_DIR/fastfetch/assets"
    cp -r "$BASE_DIR/fastfetch/assets/." "$CONFIG_DIR/fastfetch/assets/"

    if [[ "$TERMINAL" == kitty ]]; then
        sed -i '/"modules": \[/i\
    "logo": {\
        "source": "~/.config/fastfetch/assets/*.png",\
        "type": "kitty-direct",\
        "width": 32,\
        "height": 20,\
        "padding": {\
            "top": 3,\
            "left": 3\
        }\
    },' "$fastfetch_config"
    fi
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

add_terminal_package() {
    if [[ -n "$TERMINAL_PACKAGE" ]]; then
        packages+=("$TERMINAL_PACKAGE")
    fi
}

select_web_browsers() {
    checkbox_select "Select web browsers to install (press Enter to skip):" librewolf brave chrome chromium zen
    SELECTED_BROWSERS=("${CHECKBOX_SELECTION[@]}")
}

browser_package_name() {
    case "$1:$DISTRO" in
        librewolf:*) printf '%s\n' librewolf ;;
        brave:arch) printf '%s\n' brave ;;
        brave:*) printf '%s\n' brave-browser ;;
        chrome:arch) printf '%s\n' google-chrome ;;
        chrome:*) printf '%s\n' google-chrome-stable ;;
        chromium:ubuntu) printf '%s\n' chromium-browser ;;
        chromium:*) printf '%s\n' chromium ;;
        zen:*) printf '%s\n' zen-browser ;;
        *) return 1 ;;
    esac
}

browser_flatpak_app() {
    case "$1" in
        librewolf) printf '%s\n' io.gitlab.librewolf-community ;;
        brave) printf '%s\n' com.brave.Browser ;;
        chrome) printf '%s\n' com.google.Chrome ;;
        chromium) printf '%s\n' org.chromium.Chromium ;;
        zen) printf '%s\n' app.zen_browser.zen ;;
        *) return 1 ;;
    esac
}

browser_package_available() {
    local package="$1"

    case "$DISTRO" in
        ubuntu)
            apt-cache policy "$package" 2>/dev/null |
                awk '$1 == "Candidate:" && $2 != "(none)" { found = 1 } END { exit !found }'
            ;;
        arch)
            pacman -Si "$package" >/dev/null 2>&1
            ;;
        fedora)
            dnf list --available "$package" 2>/dev/null |
                awk -v prefix="$package." 'index($1, prefix) == 1 { found = 1 } END { exit !found }'
            ;;
        opensuse)
            zypper --quiet search --match-exact --type package "$package" 2>/dev/null |
                awk -F'|' -v package="$package" '
                    NF >= 3 {
                        gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2)
                        if ($2 == package) found = 1
                    }
                    END { exit !found }
                '
            ;;
    esac
}

install_flatpak_apps() {
    local -a flatpak_apps=("$@")

    if ! command -v flatpak >/dev/null 2>&1; then
        case "$DISTRO" in
            ubuntu) sudo apt install -y --no-install-recommends flatpak ;;
            arch) sudo pacman -S --needed --noconfirm flatpak ;;
            fedora) sudo dnf install -y flatpak ;;
            opensuse) sudo zypper --non-interactive install flatpak ;;
        esac
    fi

    sudo flatpak remote-add --system --if-not-exists flathub \
        https://flathub.org/repo/flathub.flatpakrepo
    sudo flatpak install --system --assumeyes flathub "${flatpak_apps[@]}"
}

install_selected_browsers() {
    local browser
    local package
    local -a repo_packages=()
    local -a flatpak_apps=()

    select_web_browsers
    if ((${#SELECTED_BROWSERS[@]} == 0)); then
        echo "Skipping browser installation."
        return
    fi

    for browser in "${SELECTED_BROWSERS[@]}"; do
        package="$(browser_package_name "$browser")"
        if browser_package_available "$package"; then
            repo_packages+=("$package")
        else
            flatpak_apps+=("$(browser_flatpak_app "$browser")")
        fi
    done

    if ((${#repo_packages[@]} > 0)); then
        case "$DISTRO" in
            ubuntu) sudo apt install -y --no-install-recommends "${repo_packages[@]}" ;;
            arch) sudo pacman -S --needed --noconfirm "${repo_packages[@]}" ;;
            fedora) sudo dnf install -y "${repo_packages[@]}" ;;
            opensuse) sudo zypper --non-interactive install "${repo_packages[@]}" ;;
        esac
    fi

    if ((${#flatpak_apps[@]} > 0)); then
        install_flatpak_apps "${flatpak_apps[@]}"
    fi
}

install_protonup_qt() {
    local package=protonup-qt

    if browser_package_available "$package"; then
        case "$DISTRO" in
            ubuntu) sudo apt install -y --no-install-recommends "$package" ;;
            arch) sudo pacman -S --needed --noconfirm "$package" ;;
            fedora) sudo dnf install -y "$package" ;;
            opensuse) sudo zypper --non-interactive install "$package" ;;
        esac
    else
        install_flatpak_apps net.davidotek.pupgui2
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
    fi
    if [[ "$INSTALL_ZSH" == true ]]; then
        cp "$BASE_DIR/$zsh_config" "$HOME/.zshrc"
    fi

    case "$DEFAULT_SHELL" in
        bash)
            cat >> "$HOME/.bashrc" <<'EOF'

if [[ $- == *i* ]] && command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
EOF
            ;;
        xonsh)
            cat >> "$HOME/.xonshrc" <<'EOF'

import shutil
if shutil.which('fastfetch'):
    fastfetch
EOF
            ;;
        zsh)
            cat >> "$HOME/.zshrc" <<'EOF'

if command -v fastfetch >/dev/null 2>&1; then
  fastfetch
fi
EOF
            ;;
    esac

    if [[ "$INSTALL_FISH" == true && ( "$DEFAULT_SHELL" == fish || "$TERMINAL" == kitty ) ]]; then
        cat >> "$FISH_CONFIG_DIR/config.fish" <<'EOF'

if status is-interactive
    function fish_greeting
        if command -q fastfetch
            fastfetch --config $HOME/.config/fastfetch/config.jsonc
        end
    end
end
EOF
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
select_terminal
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
copy_fastfetch_config
if [[ "$TERMINAL" == kitty ]]; then
    cp -r "$BASE_DIR/kitty" "$CONFIG_DIR/"
    sed -i -E "s|^[[:space:]]*shell[[:space:]].*|shell $DEFAULT_SHELL|" "$CONFIG_DIR/kitty/kitty.conf"
fi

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
        packages=(fastfetch btop lsd qtpass trash-cli bat zoxide tealdeer tmux starship asciiquarium nyancat python3 curl unzip fontconfig "$steam_package")
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo apt install -y --no-install-recommends "${packages[@]}"
        install_firacode_nerd_font
        install_protonup_qt
        install_selected_browsers
        setup_shared_tools
        copy_distro_configs "config_ubuntu.fish" "bashrc_ubuntu" "xonshrc_ubuntu" "zshrc_ubuntu"
        ;;

    arch)
        echo "Running Arch Linux specific commands"
        packages=(lsd qtpass trash-cli fastfetch btop bat zoxide starship tmux tealdeer asciiquarium nyancat python curl ttf-firacode-nerd fontconfig steam)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo pacman -Syu --needed --noconfirm "${packages[@]}"
        install_protonup_qt
        install_selected_browsers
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
        packages=(lsd qtpass trash-cli fastfetch btop bat zoxide tldr tmux starship asciiquarium nyancat python3 curl fira-code-nerd-fonts fontconfig steam)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo dnf install -y "${packages[@]}"
        install_protonup_qt
        install_selected_browsers
        setup_shared_tools
        copy_distro_configs "config_fedora.fish" "bashrc_fedora" "xonshrc_fedora" "zshrc_fedora"
        fc-cache -fv
        ;;

    opensuse)
        echo "Running Opensuse specific commands"
        sudo zypper --non-interactive --gpg-auto-import-keys refresh
        sudo zypper --non-interactive update
        packages=(lsd qtpass trash-cli fastfetch btop bat zoxide starship tmux tldr nyancat python3 curl unzip fontconfig steam)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo zypper --non-interactive install "${packages[@]}"
        install_protonup_qt
        install_firacode_nerd_font
        install_selected_browsers
        setup_shared_tools
        copy_distro_configs "config_opensuse.fish" "bashrc_opensuse" "xonshrc_opensuse" "zshrc_opensuse"
        fc-cache -fv
        ;;

    *)
        echo "Unknown distribution"
        exit 1
        ;;

esac

install_xonsh_xontribs
configure_alacritty

