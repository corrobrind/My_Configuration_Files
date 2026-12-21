#!/usr/bin/env bash
set -euo pipefail

#set working directories
BASE_DIR="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
CONFIG_DIR="$HOME/.config"
FISH_CONFIG_DIR="$CONFIG_DIR/fish"
LOCAL_BIN_DIR="$HOME/.local/bin"
INSTALL_BASH=true
INSTALL_FISH=false
INSTALL_ZSH=false
SELECTED_SHELLS=()
SHELL_PACKAGES=()
DEFAULT_SHELL=""
COPY_SHELL_CONFIGS=false
TERMINAL=""
TERMINAL_PACKAGE=""
OPENSUSE_VARIANT=""

detect_opensuse_variant() {
    local key value os_id="" pretty_name=""

    if [[ ! -r /etc/os-release ]]; then
        printf 'Error: cannot determine openSUSE variant; /etc/os-release is unavailable.\n' >&2
        return 1
    fi

    while IFS='=' read -r key value; do
        case "$key" in
            ID)
                os_id="${value#\"}"
                os_id="${os_id%\"}"
                ;;
            PRETTY_NAME)
                pretty_name="${value#\"}"
                pretty_name="${pretty_name%\"}"
                ;;
        esac
    done < /etc/os-release

    case "$os_id" in
        opensuse-tumbleweed)
            printf 'Tumbleweed\n'
            ;;
        opensuse-leap)
            printf 'Leap\n'
            ;;
        opensuse)
            case "${pretty_name,,}" in
                *tumbleweed*)
                    printf 'Tumbleweed\n'
                    ;;
                *leap*)
                    printf 'Leap\n'
                    ;;
                *)
                    printf 'Error: cannot determine whether this openSUSE installation is Leap or Tumbleweed.\n' >&2
                    return 1
                    ;;
            esac
            ;;
        *)
            printf 'Error: unsupported openSUSE variant (ID=%s).\n' "${os_id:-unknown}" >&2
            return 1
            ;;
    esac
}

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
    local cursor=0
    local key
    local key_sequence
    local status=""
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

    if [[ -t 0 && -t 1 ]]; then
        printf '\n%s\n' "$title"
        for i in "${!options[@]}"; do
            mark=" "
            [[ "${checked[$i]}" == true ]] && mark=x
            if ((i == cursor)); then
                printf ' > [%s] %s\n' "$mark" "${options[$i]}"
            else
                printf '   [%s] %s\n' "$mark" "${options[$i]}"
            fi
        done
        printf 'Use Up/Down to move, Space to select, Enter to confirm'
        if [[ "$single" != true ]]; then
            printf ' (a: all, n: none)'
        fi
        [[ -n "$status" ]] && printf ' - %s' "$status"
        printf '.\n'

        while true; do
            IFS= read -r -s -n 1 key
            if [[ "$key" == $'\x1b' ]]; then
                key_sequence=""
                IFS= read -r -s -n 1 -t 0.1 key_sequence || true
                if [[ "$key_sequence" == "[" ]]; then
                    IFS= read -r -s -n 1 -t 0.1 key_sequence || true
                    case "$key_sequence" in
                        A) cursor=$(( (cursor - 1 + ${#options[@]}) % ${#options[@]} )); status="" ;;
                        B) cursor=$(( (cursor + 1) % ${#options[@]} )); status="" ;;
                    esac
                fi
            elif [[ "$key" == " " ]]; then
                status=""
                if [[ "$single" == true ]]; then
                    for i in "${!options[@]}"; do
                        checked[i]=false
                    done
                    checked[cursor]=true
                elif [[ "${checked[$cursor]}" == true ]]; then
                    checked[cursor]=false
                else
                    checked[cursor]=true
                fi
            elif [[ "$key" == $'\n' || -z "$key" ]]; then
                if [[ "$single" != true ]]; then
                    break
                fi
                matched=false
                for i in "${!options[@]}"; do
                    [[ "${checked[$i]}" == true ]] && matched=true
                done
                if [[ "$matched" == true ]]; then
                    break
                fi
                status="Select one option with Space before confirming"
            elif [[ "$single" != true && "${key,,}" == "a" ]]; then
                status=""
                for i in "${!options[@]}"; do
                    checked[i]=true
                done
            elif [[ "$single" != true && "${key,,}" == "n" ]]; then
                status=""
                for i in "${!options[@]}"; do
                    checked[i]=false
                done
            else
                continue
            fi

            printf '\033[%dA' "$(( ${#options[@]} + 2 ))"
            printf '\r\033[2K%s\n' "$title"
            for i in "${!options[@]}"; do
                mark=" "
                [[ "${checked[$i]}" == true ]] && mark=x
                if ((i == cursor)); then
                    printf '\r\033[2K > [%s] %s\n' "$mark" "${options[$i]}"
                else
                    printf '\r\033[2K   [%s] %s\n' "$mark" "${options[$i]}"
                fi
            done
            printf '\r\033[2KUse Up/Down to move, Space to select, Enter to confirm'
            if [[ "$single" != true ]]; then
                printf ' (a: all, n: none)'
            fi
            [[ -n "$status" ]] && printf ' - %s' "$status"
            printf '.\n'
        done
    else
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
            if [[ -z "$selection" || "$selection" == "done" ]]; then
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
    fi

    CHECKBOX_SELECTION=()
    for i in "${!options[@]}"; do
        if [[ "${checked[$i]}" == true ]]; then
            CHECKBOX_SELECTION+=("${options[$i]}")
        fi
    done
}

select_shells() {
    local shell

    checkbox_select "Select any additional shells:" fish zsh
    INSTALL_FISH=false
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
            zsh)
                INSTALL_ZSH=true
                SELECTED_SHELLS+=(zsh)
                SHELL_PACKAGES+=(zsh)
                ;;
        esac
    done
}

select_terminal() {
    checkbox_select "Choose a terminal to install and configure:" --single kitty alacritty skip

    case "${CHECKBOX_SELECTION[0]:-}" in
        kitty|alacritty)
            TERMINAL="${CHECKBOX_SELECTION[0]}"
            TERMINAL_PACKAGE="${CHECKBOX_SELECTION[0]}"
            ;;
        skip|"")
            TERMINAL=""
            TERMINAL_PACKAGE=""
            echo "Skipping terminal installation and configuration."
            ;;
    esac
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

set_toml_shell() {
    local file="$1"
    local temporary_file

    mkdir -p "$(dirname -- "$file")"
    [[ -f "$file" ]] || : > "$file"
    temporary_file="$(mktemp "$(dirname -- "$file")/.tmp.XXXXXX")"
    awk -v program="$DEFAULT_SHELL" '
        function write_shell() {
            print "shell = { program = \"" program "\" }"
            shell_written = 1
        }
        BEGIN { in_terminal = 0; terminal_found = 0; shell_written = 0 }
        /^[[:space:]]*\[terminal\][[:space:]]*(#.*)?$/ {
            if (in_terminal && !shell_written) write_shell()
            in_terminal = 1
            terminal_found = 1
            print
            next
        }
        /^[[:space:]]*\[/ {
            if (in_terminal && !shell_written) write_shell()
            in_terminal = 0
        }
        in_terminal && /^[[:space:]]*shell[[:space:]]*=/ {
            if (!shell_written) write_shell()
            next
        }
        { print }
        END {
            if (in_terminal && !shell_written) write_shell()
            if (!terminal_found) {
                if (NR > 0) print ""
                print "[terminal]"
                write_shell()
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
        set_toml_shell "$alacritty_config_dir/alacritty.toml"
    elif [[ -f "$alacritty_config_dir/alacritty.yml" ]]; then
        set_yaml_shell "$alacritty_config_dir/alacritty.yml"
    elif [[ -f "$alacritty_config_dir/alacritty.yaml" ]]; then
        set_yaml_shell "$alacritty_config_dir/alacritty.yaml"
    else
        set_toml_shell "$alacritty_config_dir/alacritty.toml"
    fi
}

copy_fastfetch_config() {
    local fastfetch_config="$CONFIG_DIR/fastfetch/config.jsonc"

    mkdir -p "$CONFIG_DIR/fastfetch"
    cp "$BASE_DIR/fastfetch/config.jsonc" "$fastfetch_config"
    mkdir -p "$CONFIG_DIR/fastfetch/assets"
    cp -R "$BASE_DIR/fastfetch/assets/." "$CONFIG_DIR/fastfetch/assets/"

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
            ubuntu|arch|fedora|opensuse|void)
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
        chrome:void) printf '%s\n' google-chrome ;;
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
        void)
            xbps-query -R -p pkgver "$package" >/dev/null 2>&1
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
            void) sudo xbps-install -Sy flatpak ;;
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
            void) sudo xbps-install -Sy "${repo_packages[@]}" ;;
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
            void) sudo xbps-install -Sy "$package" ;;
        esac
    else
        install_flatpak_apps net.davidotek.pupgui2
    fi
}

copy_distro_configs() {
    local fish_config="$1"
    local bash_config="$2"
    local zsh_config="$3"
    local config_file
    local -a copied_configs=()

    if [[ "$COPY_SHELL_CONFIGS" != true ]]; then
        echo "Skipping shell configuration files."
        return
    fi

    if [[ "$INSTALL_FISH" == true ]]; then
        cp "$BASE_DIR/$fish_config" "$FISH_CONFIG_DIR/config.fish"
        copied_configs+=("$FISH_CONFIG_DIR/config.fish")
    fi
    if [[ "$INSTALL_BASH" == true ]]; then
        cp "$BASE_DIR/$bash_config" "$HOME/.bashrc"
        copied_configs+=("$HOME/.bashrc")
    fi
    if [[ "$INSTALL_ZSH" == true ]]; then
        cp "$BASE_DIR/$zsh_config" "$HOME/.zshrc"
        copied_configs+=("$HOME/.zshrc")
    fi

    if [[ "$DISTRO" == opensuse && "$OPENSUSE_VARIANT" == Leap ]]; then
        for config_file in "${copied_configs[@]}"; do
            sed -i \
                -e 's/zypper dup/zypper up/g' \
                -e 's/zypper dist-upgrade/zypper up/g' \
                "$config_file"
        done
    fi

    case "$DEFAULT_SHELL" in
        bash)
            cat >> "$HOME/.bashrc" <<'EOF'

if [[ $- == *i* ]] && command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
EOF
            ;;
        zsh)
            cat >> "$HOME/.zshrc" <<'EOF'

        if [[ -o interactive ]] && command -v fastfetch >/dev/null 2>&1; then
  fastfetch
fi
EOF
            ;;
    esac

    if [[ "$INSTALL_FISH" == true && "$DEFAULT_SHELL" == fish ]]; then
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

install_user_scripts() {
    local scripts_dir="$HOME/Scripts"

    mkdir -p "$scripts_dir"
    sed "s/^DEFAULT_DISTRO=\"\"$/DEFAULT_DISTRO=\"$DISTRO\"/" \
        "$BASE_DIR/maintenance.sh" > "$scripts_dir/maintenance.sh"
    chmod 0755 "$scripts_dir/maintenance.sh"
    cp "$BASE_DIR/organizedlfolder.sh" "$scripts_dir/organizedlfolder.sh"
    chmod 0755 "$scripts_dir/organizedlfolder.sh"
    cp "$BASE_DIR/tests/organizedlfolder_test.sh" "$scripts_dir/organizedlfolder_test.sh"
    chmod 0755 "$scripts_dir/organizedlfolder_test.sh"
    echo "Installed maintenance, folder-organization, and test scripts to $scripts_dir"
}

copy_starship_configs() {
    local selected_configs=""

    if [[ "$INSTALL_BASH" == true ]]; then
        selected_configs="Bash"
    fi
    if [[ "$INSTALL_ZSH" == true ]]; then
        if [[ -n "$selected_configs" ]]; then
            selected_configs+=", "
        fi
        selected_configs+="Zsh"
    fi
    if [[ "$INSTALL_FISH" == true ]]; then
        if [[ -n "$selected_configs" ]]; then
            selected_configs+=", "
        fi
        selected_configs+="Fish"
    fi
    if [[ -z "$selected_configs" ]]; then
        echo "Skipping Starship TOML files; Bash, Zsh, and Fish were not selected."
        return
    fi

    while true; do
        read -r -p "Do you want to copy the Starship TOML files for selected shells ($selected_configs) (y/yes or n/no)? " yn
        case "${yn,,}" in
            y|yes)
                if [[ "$INSTALL_BASH" == true ]]; then
                    cp "$BASE_DIR/starship_bash.toml" "$CONFIG_DIR/"
                fi
                if [[ "$INSTALL_ZSH" == true ]]; then
                    cp "$BASE_DIR/starship_zsh.toml" "$CONFIG_DIR/"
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
read -r -p "Enter your Linux distro (ubuntu/arch/fedora/opensuse/void): " DISTRO
DISTRO="${DISTRO,,}"

case "$DISTRO" in
    ubuntu|arch|fedora|opensuse|void) ;;
    *)
        echo "Unknown distribution: $DISTRO" >&2
        exit 1
        ;;
esac

if [[ "$DISTRO" == opensuse ]]; then
    if ! OPENSUSE_VARIANT="$(detect_opensuse_variant)"; then
        exit 1
    fi
    echo "Detected openSUSE $OPENSUSE_VARIANT."
fi

select_shells
select_terminal
select_default_shell
select_shell_config_copy

#creates shell configuration, wallpaper directories and account icon directories
mkdir -p "$CONFIG_DIR"
if [[ "$INSTALL_FISH" == true ]]; then
    mkdir -p "$FISH_CONFIG_DIR"
fi

case "$DISTRO" in
    ubuntu) copy_distro_configs "config_ubuntu.fish" "bashrc_ubuntu" "zshrc_ubuntu" ;;
    arch) copy_distro_configs "config_arch.fish" "bashrc_arch" "zshrc_arch" ;;
    fedora) copy_distro_configs "config_fedora.fish" "bashrc_fedora" "zshrc_fedora" ;;
    opensuse) copy_distro_configs "config_opensuse.fish" "bashrc_opensuse" "zshrc_opensuse" ;;
    void) copy_distro_configs "config_void.fish" "bashrc_void" "zshrc_void" ;;
esac

install_user_scripts

sudo mkdir -p /usr/share/wallpapers /var/lib/AccountsService/icons
sudo mkdir -p /etc/NetworkManager/conf.d

# Copy dot files to their appropriate locations.
copy_fastfetch_config
if [[ "$TERMINAL" == kitty ]]; then
    cp -R "$BASE_DIR/kitty" "$CONFIG_DIR/"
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
        if apt-cache policy steam-installer |
            awk '$1 == "Candidate:" && $2 != "(none)" { found = 1 } END { exit !found }'; then
            steam_package=steam-installer
        fi
        packages=(fastfetch btop lsd duf qtpass trash-cli bat zoxide tealdeer tmux starship asciiquarium nyancat python3 curl unzip fontconfig fonts-noto-cjk "$steam_package")
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo apt install -y --no-install-recommends "${packages[@]}"
        install_firacode_nerd_font
        install_protonup_qt
        install_selected_browsers
        setup_shared_tools
        ;;

    arch)
        echo "Running Arch Linux specific commands"
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide starship tmux tealdeer asciiquarium nyancat python curl ttf-firacode-nerd fontconfig noto-fonts-cjk steam)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo pacman -Syu --needed --noconfirm "${packages[@]}"
        install_protonup_qt
        install_selected_browsers
        setup_shared_tools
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
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide tldr tmux starship asciiquarium nyancat python3 curl fira-code-nerd-fonts fontconfig google-noto-sans-cjk-fonts steam)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo dnf install -y "${packages[@]}"
        install_protonup_qt
        install_selected_browsers
        setup_shared_tools
        fc-cache -fv
        ;;

    opensuse)
        echo "Running Opensuse specific commands"
        sudo zypper --non-interactive --gpg-auto-import-keys refresh
        sudo zypper --non-interactive update
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide starship tmux tldr nyancat python3 curl unzip fontconfig steam google-noto-sans-cjk-fonts)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo zypper --non-interactive install "${packages[@]}"
        install_protonup_qt
        install_firacode_nerd_font
        install_selected_browsers
        setup_shared_tools
        fc-cache -fv
        ;;

    void)
        echo "Running Void Linux specific commands"
        sudo xbps-install -Syu -y
        steam_packages=()
        if [[ "$(uname -m)" == x86_64 ]] && xbps-query -p pkgver glibc >/dev/null 2>&1; then
            sudo xbps-install -Sy void-repo-nonfree void-repo-multilib void-repo-multilib-nonfree
            sudo xbps-install -S
            steam_packages=(steam libgcc-32bit libstdc++-32bit libdrm-32bit libglvnd-32bit mesa-dri-32bit)
        else
            echo "Skipping Steam; it requires x86_64 with glibc on Void Linux."
        fi
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide tealdeer tmux starship asciiquarium nyancat python3 curl unzip fontconfig font-firacode noto-fonts-cjk "${steam_packages[@]}")
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo xbps-install -Sy "${packages[@]}"
        install_firacode_nerd_font
        install_protonup_qt
        install_selected_browsers
        setup_shared_tools
        ;;

    *)
        echo "Unknown distribution"
        exit 1
        ;;

esac

configure_alacritty

