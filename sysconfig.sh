#!/usr/bin/env bash
set -euo pipefail

# Resolve repository and user configuration paths used throughout installation.
BASE_DIR="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
CONFIG_DIR="$HOME/.config"
FISH_CONFIG_DIR="$CONFIG_DIR/fish"
LOCAL_BIN_DIR="$HOME/.local/bin"

# Track requested shells, terminal, and distro-specific setup decisions.
INSTALL_BASH=true
INSTALL_FISH=false
INSTALL_ZSH=false
INSTALL_WALLPAPERS=false
INSTALL_ACCOUNT_AVATAR=false
INSTALL_WIFI_POWERSAVE_CONFIG=false
INSTALL_STEAM=false
WIFI_POWERSAVE_BACKEND=""
SELECTED_SHELLS=()
SHELL_PACKAGES=()
DEFAULT_SHELL=""
COPY_SHELL_CONFIGS=false
TERMINAL=""
TERMINAL_PACKAGE=""
OPENSUSE_VARIANT=""
IWD_WIFI_DRIVERS=""

# Preserve an existing target beside itself before the installer replaces it.
backup_existing_path() {
    local target="$1"
    local use_sudo="${2:-false}"
    local timestamp backup_path suffix=0

    if [[ ! -e "$target" && ! -L "$target" ]]; then
        return 0
    fi

    timestamp="$(date +%Y%m%d%H%M%S)"
    backup_path="${target}.backup-${timestamp}"
    while [[ -e "$backup_path" || -L "$backup_path" ]]; do
        suffix=$((suffix + 1))
        backup_path="${target}.backup-${timestamp}-${suffix}"
    done

    if [[ "$use_sudo" == true ]]; then
        sudo cp -a -- "$target" "$backup_path"
    else
        cp -a -- "$target" "$backup_path"
    fi
    printf 'Backed up %s to %s\n' "$target" "$backup_path"
}

# Distinguish Leap from Tumbleweed so package updates use the right workflow.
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

# Install shared command-line helpers used by the shell profiles.
setup_shared_tools() {
    mkdir -p "$LOCAL_BIN_DIR"
    curl --fail --location --retry 3 \
        https://raw.githubusercontent.com/will8211/unimatrix/master/unimatrix.py \
        --output "$LOCAL_BIN_DIR/unimatrix"
    chmod 0755 "$LOCAL_BIN_DIR/unimatrix"

    tldr --update 2>/dev/null || true
}

# Download and register FiraCode Nerd Font for the current user.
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

# Collect multi-select and required single-choice answers interactively or by input.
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

# Convert selected optional shells into package names and installer flags.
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
                if [[ "$DISTRO" == void ]]; then
                    SHELL_PACKAGES+=(fish-shell)
                else
                    SHELL_PACKAGES+=(fish)
                fi
                ;;
            zsh)
                INSTALL_ZSH=true
                SELECTED_SHELLS+=(zsh)
                SHELL_PACKAGES+=(zsh)
                ;;
        esac
    done
}

# Record the chosen terminal and its distro package name.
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

# Choose the terminal's shell without changing the account's login shell.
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

# Add or update Alacritty's shell setting in TOML format.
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

# Add or update Alacritty's shell setting in legacy YAML format.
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

# Configure the existing Alacritty format, backing it up before editing.
configure_alacritty() {
    local alacritty_config_dir="$CONFIG_DIR/alacritty"

    if [[ "$TERMINAL" != alacritty ]]; then
        return
    fi

    if [[ -f "$alacritty_config_dir/alacritty.toml" ]]; then
        backup_existing_path "$alacritty_config_dir/alacritty.toml"
        set_toml_shell "$alacritty_config_dir/alacritty.toml"
    elif [[ -f "$alacritty_config_dir/alacritty.yml" ]]; then
        backup_existing_path "$alacritty_config_dir/alacritty.yml"
        set_yaml_shell "$alacritty_config_dir/alacritty.yml"
    elif [[ -f "$alacritty_config_dir/alacritty.yaml" ]]; then
        backup_existing_path "$alacritty_config_dir/alacritty.yaml"
        set_yaml_shell "$alacritty_config_dir/alacritty.yaml"
    else
        set_toml_shell "$alacritty_config_dir/alacritty.toml"
    fi
}

# Install Fastfetch's user config and assets, enabling Kitty image output if selected.
copy_fastfetch_config() {
    local fastfetch_config="$CONFIG_DIR/fastfetch/config.jsonc"

    mkdir -p "$CONFIG_DIR/fastfetch"
    backup_existing_path "$fastfetch_config"
    cp "$BASE_DIR/fastfetch/config.jsonc" "$fastfetch_config"
    backup_existing_path "$CONFIG_DIR/fastfetch/assets"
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

# Ask whether the selected shell startup files should be replaced with repo configs.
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

# Ask whether the system-wide wallpaper collection should be installed.
select_wallpapers() {
    local answer

    while true; do
        read -r -p "Do you want to install the wallpapers? (y/yes or n/no)? " answer
        case "${answer,,}" in
            y|yes)
                INSTALL_WALLPAPERS=true
                return
                ;;
            n|no)
                INSTALL_WALLPAPERS=false
                return
                ;;
            *)
                echo "Invalid response. Please enter y/yes or n/no." >&2
                ;;
        esac
    done
}

# Ask whether to set the current user's system-wide account avatar.
select_account_avatar() {
    local answer

    while true; do
        read -r -p "Do you want to install the account avatar? (y/yes or n/no)? " answer
        case "${answer,,}" in
            y|yes)
                INSTALL_ACCOUNT_AVATAR=true
                return
                ;;
            n|no)
                INSTALL_ACCOUNT_AVATAR=false
                return
                ;;
            *)
                echo "Invalid response. Please enter y/yes or n/no." >&2
                ;;
        esac
    done
}

# Explain the tradeoff before asking whether to disable Wi-Fi power saving.
select_wifi_powersave_config() {
    local answer

    printf '%s\n' \
        'This disables Wi-Fi power saving. It may help if your adapter or driver causes Wi-Fi drops, instability, or poor latency/throughput, but it uses more power and can reduce battery life.' \
        'NetworkManager uses its own config. iwd can disable power saving for detected drivers; other Arch/Void managers use a udev-triggered iw setting.' \
        'It is most useful when troubleshooting Wi-Fi issues or on systems usually connected to power; leave it off if Wi-Fi is reliable and battery life matters.'
    while true; do
        read -r -p "Do you want to disable Wi-Fi power saving? (y/yes or n/no)? " answer
        case "${answer,,}" in
            y|yes)
                INSTALL_WIFI_POWERSAVE_CONFIG=true
                return
                ;;
            n|no)
                INSTALL_WIFI_POWERSAVE_CONFIG=false
                return
                ;;
            *)
                echo "Invalid response. Please enter y/yes or n/no." >&2
                ;;
        esac
    done
}

# Ask whether Steam should be included in the distro setup.
select_steam() {
    local answer

    while true; do
        read -r -p "Do you want to install Steam? (y/yes or n/no)? " answer
        case "${answer,,}" in
            y|yes)
                INSTALL_STEAM=true
                return
                ;;
            n|no)
                INSTALL_STEAM=false
                return
                ;;
            *)
                echo "Invalid response. Please enter y/yes or n/no." >&2
                ;;
        esac
    done
}

# Ask before enabling a package repository solely to provide Steam.
confirm_steam_repository_enable() {
    local repository="$1"
    local answer

    while true; do
        read -r -p "Steam is unavailable in the enabled repositories. Enable $repository? (y/yes or n/no)? " answer
        case "${answer,,}" in
            y|yes)
                return 0
                ;;
            n|no)
                return 1
                ;;
            *)
                echo "Invalid response. Please enter y/yes or n/no." >&2
                ;;
        esac
    done
}

# Check whether NetworkManager currently manages at least one Wi-Fi device.
networkmanager_manages_wifi() {
    local device_status

    command -v nmcli >/dev/null 2>&1 || return 2
    device_status="$(LC_ALL=C nmcli --terse --fields TYPE,STATE device status)" || return 2
    awk -F: '$1 == "wifi" && $2 != "unmanaged" { managed = 1 } END { exit !managed }' <<< "$device_status"
}

# Check for a wireless interface without depending on a particular network manager.
wifi_interface_present() {
    local interface_path

    for interface_path in /sys/class/net/*/wireless; do
        [[ -d "$interface_path" ]] && return 0
    done
    return 1
}

# Check whether the iwd daemon is active on the selected init system.
iwd_service_active() {
    case "$DISTRO" in
        arch)
            command -v systemctl >/dev/null 2>&1 &&
                systemctl is-active --quiet iwd.service
            ;;
        void)
            command -v sv >/dev/null 2>&1 &&
                [[ -e /var/service/iwd ]] &&
                sv status /var/service/iwd >/dev/null 2>&1
            ;;
        *)
            return 1
            ;;
    esac
}

# Return the detected kernel drivers for wireless interfaces as a comma list.
wifi_driver_names() {
    local interface_path driver_path driver existing found
    local -a drivers=()

    for interface_path in /sys/class/net/*/wireless; do
        [[ -d "$interface_path" ]] || continue
        driver_path="${interface_path%/wireless}/device/driver"
        [[ -L "$driver_path" ]] || continue
        driver="$(basename -- "$(readlink -f -- "$driver_path")")"
        [[ -n "$driver" ]] || continue

        found=false
        for existing in "${drivers[@]}"; do
            if [[ "$existing" == "$driver" ]]; then
                found=true
                break
            fi
        done
        if [[ "$found" == false ]]; then
            drivers+=("$driver")
        fi
    done

    if ((${#drivers[@]})); then
        local IFS=,
        printf '%s\n' "${drivers[*]}"
    fi
}

# Configure iwd's native driver quirk for the Wi-Fi drivers detected locally.
configure_iwd_wifi_powersave() {
    local driver_list="$1"
    local config_path=/etc/iwd/main.conf
    local temp_config

    temp_config="$(mktemp)"
    if [[ -f "$config_path" ]]; then
        if ! awk -v drivers="$driver_list" '
            /^[[:space:]]*\[[^]]+\][[:space:]]*$/ {
                if (in_section && !found_key) {
                    print "PowerSaveDisable=" drivers
                    found_key = 1
                }
                in_section = ($0 ~ /^[[:space:]]*\[DriverQuirks\][[:space:]]*$/)
                if (in_section) found_section = 1
                print
                next
            }
            in_section && /^[[:space:]]*PowerSaveDisable[[:space:]]*=/ {
                if (!found_key) {
                    print "PowerSaveDisable=" drivers
                    found_key = 1
                }
                next
            }
            { print }
            END {
                if (in_section && !found_key) print "PowerSaveDisable=" drivers
                if (!found_section) print "\n[DriverQuirks]\nPowerSaveDisable=" drivers
            }
        ' "$config_path" > "$temp_config"; then
            rm -f -- "$temp_config"
            printf 'Unable to update iwd configuration; skipping its native power-saving setting.\n' >&2
            return 1
        fi
    else
        printf '[DriverQuirks]\nPowerSaveDisable=%s\n' "$driver_list" > "$temp_config"
    fi

    if [[ -f "$config_path" ]] && cmp -s -- "$temp_config" "$config_path"; then
        rm -f -- "$temp_config"
        return
    fi
    backup_existing_path "$config_path" true
    if ! sudo install -D -m 0644 "$temp_config" "$config_path"; then
        rm -f -- "$temp_config"
        printf 'Unable to install iwd configuration; skipping its native power-saving setting.\n' >&2
        return 1
    fi
    rm -f -- "$temp_config"
    printf 'Configured iwd PowerSaveDisable for detected driver(s): %s\n' "$driver_list"
    printf 'The native iwd setting applies after iwd restarts; the current interface will be updated after package installation.\n'
}

# Stop the polling service installed by older versions of the installer.
disable_legacy_iw_powersave_service() {
    local service_link=/var/service/wifi-powersave-off
    local service_target

    case "$DISTRO" in
        arch)
            if systemctl is-active --quiet wifi-powersave-off.service ||
                systemctl is-enabled --quiet wifi-powersave-off.service; then
                if ! sudo systemctl disable --now wifi-powersave-off.service; then
                    printf 'Unable to stop the previous iw power-saving service.\n' >&2
                fi
            fi
            ;;
        void)
            if [[ -L "$service_link" ]]; then
                service_target="$(readlink -f -- "$service_link")"
                if [[ "$service_target" == /etc/sv/wifi-powersave-off ]]; then
                    if sudo sv down "$service_link"; then
                        backup_existing_path "$service_link" true
                        sudo rm -- "$service_link"
                    else
                        printf 'Unable to stop the previous runit iw power-saving service.\n' >&2
                    fi
                fi
            elif [[ -e "$service_link" ]]; then
                printf 'Leaving existing non-symlink path %s unchanged.\n' "$service_link" >&2
            fi
            ;;
    esac
}

# Remove this installer's udev hook when a native manager configuration is used.
remove_iw_wifi_powersave_udev_hook() {
    local rule_path=/etc/udev/rules.d/80-wifi-powersave-off.rules
    local source_rule="$BASE_DIR/udev/80-wifi-powersave-off.rules"

    if [[ -f "$rule_path" ]] && cmp -s -- "$source_rule" "$rule_path"; then
        backup_existing_path "$rule_path" true
        sudo rm -- "$rule_path"
        if ! sudo udevadm control --reload-rules; then
            printf 'Unable to reload udev after removing the iw hook.\n' >&2
        fi
    elif [[ -e "$rule_path" ]]; then
        printf 'Leaving customized udev rule %s unchanged.\n' "$rule_path" >&2
    fi
}

# Install a udev-triggered iw hook for managers without a native setting.
install_iw_wifi_powersave_udev_hook() {
    local helper_path="/usr/local/libexec/wifi-powersave-off.sh"
    local rule_path="/etc/udev/rules.d/80-wifi-powersave-off.rules"
    disable_legacy_iw_powersave_service
    backup_existing_path "$helper_path" true
    sudo install -D -m 0755 "$BASE_DIR/wifi-powersave-off.sh" "$helper_path"
    backup_existing_path "$rule_path" true
    sudo install -D -m 0644 "$BASE_DIR/udev/80-wifi-powersave-off.rules" "$rule_path"
    if ! sudo udevadm control --reload-rules; then
        printf 'Unable to reload udev rules; the Wi-Fi hook will apply after the next device event.\n' >&2
    fi
    if ! sudo "$helper_path"; then
        printf 'Unable to apply the iw power-saving setting to current interfaces.\n' >&2
    fi
}

# Add iw when a direct or iwd-backed power-saving setting is selected.
add_iw_wifi_powersave_package() {
    if [[ "$WIFI_POWERSAVE_BACKEND" == iw || "$WIFI_POWERSAVE_BACKEND" == iwd ]]; then
        packages+=(iw)
    fi
}

# Add packages required by the copied shell configuration files.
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

# Include the selected terminal in the distro package list.
add_terminal_package() {
    if [[ -n "$TERMINAL_PACKAGE" ]]; then
        packages+=("$TERMINAL_PACKAGE")
    fi
}

# Collect browser choices for repository or Flatpak installation.
select_web_browsers() {
    checkbox_select "Select web browsers to install (press Enter to skip):" librewolf brave chrome chromium zen
    SELECTED_BROWSERS=("${CHECKBOX_SELECTION[@]}")
}

# Map a browser choice to its distro repository package name.
browser_package_name() {
    case "$1:$DISTRO" in
        librewolf:*) printf '%s\n' librewolf ;;
        brave:arch) printf '%s\n' brave ;;
        brave:void) printf '%s\n' brave ;;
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

# Map a browser choice to its Flathub application ID.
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

# Check whether a package is available from the selected distro's repositories.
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

# Install only package names that are available in the selected distro repositories.
install_available_packages() {
    local package
    local -a available=()

    for package in "$@"; do
        if browser_package_available "$package"; then
            available+=("$package")
        else
            echo "Skipping unavailable package: $package" >&2
        fi
    done

    if ((${#available[@]} == 0)); then
        return
    fi

    case "$DISTRO" in
        ubuntu) sudo apt install -y --no-install-recommends "${available[@]}" ;;
        arch) sudo pacman -S --needed --noconfirm "${available[@]}" ;;
        fedora) sudo dnf install -y "${available[@]}" ;;
        opensuse) sudo zypper --non-interactive install "${available[@]}" ;;
        void) sudo xbps-install -Sy "${available[@]}" ;;
    esac
}

# Select Ubuntu's preferred Steam package from the enabled APT components.
ubuntu_steam_package() {
    local package

    for package in steam-installer steam; do
        if browser_package_available "$package"; then
            printf '%s\n' "$package"
            return 0
        fi
    done
    return 1
}

# Report whether Ubuntu's enabled APT indexes include multiverse.
ubuntu_multiverse_enabled() {
    local apt_policy

    apt_policy="$(apt-cache policy 2>/dev/null)" || return 1
    grep -Eq '/multiverse([[:space:]]|$)' <<< "$apt_policy"
}

# Install Steam on Ubuntu, offering to enable multiverse only when needed.
install_ubuntu_steam() {
    local package=""

    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi

    if ! package="$(ubuntu_steam_package)"; then
        if ubuntu_multiverse_enabled; then
            echo "Steam is unavailable in the enabled Ubuntu repositories; skipping Steam installation." >&2
            return
        fi
        if ! confirm_steam_repository_enable "Ubuntu multiverse"; then
            echo "Skipping Steam installation."
            return
        fi
        if ! command -v add-apt-repository >/dev/null 2>&1; then
            if ! sudo apt install -y --no-install-recommends software-properties-common; then
                echo "Unable to install add-apt-repository; skipping Steam installation." >&2
                return
            fi
        fi
        if ! sudo add-apt-repository --yes multiverse; then
            echo "Unable to enable Ubuntu multiverse; skipping Steam installation." >&2
            return
        fi
        if ! sudo apt update; then
            echo "Unable to refresh APT indexes; skipping Steam installation." >&2
            return
        fi
        if ! package="$(ubuntu_steam_package)"; then
            echo "Steam is still unavailable after enabling multiverse; skipping Steam installation." >&2
            return
        fi
    fi

    if ! sudo apt install -y --no-install-recommends "$package"; then
        echo "Steam installation failed; continuing without Steam." >&2
    fi
}

# Report whether Arch's multilib repository is enabled in pacman.conf.
arch_multilib_enabled() {
    local repository_list

    repository_list="$(pacman-conf --repo-list)" || return 2
    grep -Fxq multilib <<< "$repository_list"
}

# Enable Arch multilib only after explicit user approval.
prepare_arch_steam_repository() {
    local pacman_conf=/etc/pacman.conf

    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi
    if arch_multilib_enabled; then
        return
    fi
    if ! pacman-conf --repo-list >/dev/null 2>&1; then
        printf 'Unable to inspect Arch repositories; skipping Steam.\n' >&2
        return
    fi
    if ! confirm_steam_repository_enable "Arch's official multilib repository"; then
        echo "Skipping Steam installation because multilib is disabled."
        return
    fi

    backup_existing_path "$pacman_conf" true
    if grep -Eq '^[[:space:]]*#[[:space:]]*\[multilib\][[:space:]]*$' "$pacman_conf"; then
        if ! sudo sed -i -E '
            /^[[:space:]]*#[[:space:]]*\[multilib\][[:space:]]*$/,/^[[:space:]]*#?[[:space:]]*\[/ {
                s/^([[:space:]]*)#[[:space:]]*(\[multilib\][[:space:]]*)$/\1\2/
                s/^([[:space:]]*)#[[:space:]]*(Include[[:space:]]*=)/\1\2/
            }
        ' "$pacman_conf"
        then
            printf 'Unable to edit %s; skipping Steam.\n' "$pacman_conf" >&2
            return
        fi
    elif grep -Eq '^[[:space:]]*\[multilib\][[:space:]]*$' "$pacman_conf"; then
        printf 'Pacman has an unrecognized multilib configuration; skipping Steam.\n' >&2
        return
    else
        if ! printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' |
            sudo tee -a "$pacman_conf" >/dev/null; then
            printf 'Unable to update %s; skipping Steam.\n' "$pacman_conf" >&2
            return
        fi
    fi

    if ! arch_multilib_enabled; then
        printf 'Failed to enable Arch multilib in %s; skipping Steam.\n' "$pacman_conf" >&2
    fi
}

# Install Steam from Arch multilib after the package database is refreshed.
install_arch_steam() {
    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi
    if ! arch_multilib_enabled; then
        echo "Skipping Steam installation because multilib is not enabled."
        return
    fi
    if ! pacman -Si steam >/dev/null 2>&1; then
        echo "Steam is unavailable in the enabled Arch repositories; skipping Steam installation." >&2
        return
    fi
    if ! sudo pacman -S --needed --noconfirm steam; then
        echo "Steam installation failed; continuing without Steam." >&2
    fi
}

# Report whether Fedora's enabled repositories include RPM Fusion.
fedora_rpmfusion_enabled() {
    dnf repolist --enabled -q 2>/dev/null |
        awk '$1 ~ /^rpmfusion-nonfree(-|$)/ { found = 1 } END { exit !found }'
}

# Offer RPM Fusion when Steam is not available from Fedora's enabled repos.
prepare_fedora_steam_repository() {
    if [[ "$INSTALL_STEAM" != true ]] || browser_package_available steam; then
        return
    fi
    if fedora_rpmfusion_enabled; then
        echo "Steam is unavailable in Fedora's enabled repositories; skipping Steam installation." >&2
        return
    fi
    if ! confirm_steam_repository_enable "RPM Fusion's free and nonfree repositories"; then
        echo "Skipping Steam installation."
        return
    fi

    if ! sudo dnf install -y \
        "https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
        "https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"; then
        echo "Unable to enable RPM Fusion; skipping Steam installation." >&2
        return
    fi
    if ! sudo dnf makecache --refresh; then
        echo "Unable to refresh Fedora repositories; skipping Steam installation." >&2
    fi
}

# Install Steam from Fedora's enabled repositories if it is now available.
install_fedora_steam() {
    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi
    if ! browser_package_available steam; then
        echo "Steam is unavailable in the enabled Fedora repositories; skipping Steam installation." >&2
        return
    fi
    if ! sudo dnf install -y steam; then
        echo "Steam installation failed; continuing without Steam." >&2
    fi
}

# Select the matching openSUSE Games repository URL for the detected release.
opensuse_steam_repository_url() {
    local version

    case "$OPENSUSE_VARIANT" in
        Tumbleweed)
            printf '%s\n' "https://download.opensuse.org/repositories/games/openSUSE_Tumbleweed/"
            ;;
        Leap)
            version="$(awk -F= '$1 == "VERSION_ID" { gsub(/"/, "", $2); print $2; exit }' /etc/os-release)"
            if [[ -z "$version" ]]; then
                return 1
            fi
            printf 'https://download.opensuse.org/repositories/games/%s/\n' "$version"
            ;;
        *)
            return 1
            ;;
    esac
}

# Offer the openSUSE Games repository if Steam is absent from enabled repos.
prepare_opensuse_steam_repository() {
    local repository_url
    local repository_list
    local repository_entry
    local repository_alias=steam-games
    local repository_added=false

    if [[ "$INSTALL_STEAM" != true ]] || browser_package_available steam; then
        return
    fi
    if ! repository_url="$(opensuse_steam_repository_url)"; then
        printf 'No Games repository URL is known for openSUSE %s; skipping Steam.\n' "$OPENSUSE_VARIANT" >&2
        return
    fi
    repository_list="$(sudo zypper --non-interactive lr --uri)" || {
        printf 'Unable to inspect openSUSE repositories; skipping Steam.\n' >&2
        return
    }
    repository_entry="$(awk -F'|' -v url="$repository_url" '
        NF >= 8 && index($NF, url) {
            alias = $2
            enabled = $4
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", alias)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", enabled)
            print alias "|" enabled
            exit
        }
    ' <<< "$repository_list")"
    if [[ -n "$repository_entry" ]]; then
        repository_alias="${repository_entry%%|*}"
        if [[ "${repository_entry#*|}" != "Yes" ]]; then
            if ! confirm_steam_repository_enable "the configured openSUSE Games repository"; then
                echo "Skipping Steam installation."
                return
            fi
            if ! sudo zypper --non-interactive modifyrepo --enable "$repository_alias"; then
                echo "Unable to enable the openSUSE Games repository; skipping Steam." >&2
                return
            fi
        else
            return
        fi
    else
        if ! confirm_steam_repository_enable "the openSUSE Games repository"; then
            echo "Skipping Steam installation."
            return
        fi
        if ! sudo zypper --non-interactive addrepo --refresh --gpgcheck \
            "$repository_url" "$repository_alias"; then
            printf 'Unable to add the openSUSE Games repository; skipping Steam.\n' >&2
            return
        fi
        repository_added=true
    fi
    if ! sudo zypper --non-interactive --gpg-auto-import-keys refresh; then
        if [[ "$repository_added" == true ]]; then
            if ! sudo zypper --non-interactive removerepo "$repository_alias"; then
                printf 'Unable to remove the newly added openSUSE repository %s.\n' "$repository_alias" >&2
            fi
        fi
        printf 'Unable to refresh the openSUSE Games repository; Steam will be skipped.\n' >&2
    fi
}

# Install Steam from the openSUSE repositories when available.
install_opensuse_steam() {
    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi
    if ! browser_package_available steam; then
        echo "Steam is unavailable in the enabled openSUSE repositories; skipping Steam installation." >&2
        return
    fi
    if ! sudo zypper --non-interactive install steam; then
        echo "Steam installation failed; continuing without Steam." >&2
    fi
}

# Check whether Void can support Steam's x86_64 glibc package set.
void_steam_supported() {
    [[ "$(uname -m)" == x86_64 ]] && xbps-query -p pkgver glibc >/dev/null 2>&1
}

# Offer Void's official subrepositories only when Steam needs them.
prepare_void_steam_repositories() {
    local package
    local -a required_repositories=(
        void-repo-nonfree
        void-repo-multilib
        void-repo-multilib-nonfree
    )
    local -a missing_repositories=()

    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi
    if ! void_steam_supported; then
        echo "Skipping Steam; Void Steam packages require x86_64 with glibc."
        return
    fi
    for package in "${required_repositories[@]}"; do
        if ! xbps-query -p pkgver "$package" >/dev/null 2>&1; then
            missing_repositories+=("$package")
        fi
    done
    if ((${#missing_repositories[@]} == 0)); then
        return
    fi
    if ! confirm_steam_repository_enable "Void's nonfree and multilib repositories"; then
        echo "Skipping Steam installation."
        return
    fi
    if ! sudo xbps-install -Sy "${missing_repositories[@]}"; then
        echo "Unable to enable Void Steam repositories; continuing without Steam." >&2
    fi
}

# Install Steam from Void's enabled repositories if the platform is supported.
install_void_steam() {
    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi
    if ! void_steam_supported; then
        return
    fi
    if ! xbps-query -R -p pkgver steam >/dev/null 2>&1; then
        echo "Steam is unavailable in the enabled Void repositories; skipping Steam installation." >&2
        return
    fi
    if ! sudo xbps-install -Sy steam; then
        echo "Steam installation failed; continuing without Steam." >&2
    fi
}

# Ensure Flatpak and Flathub are configured, then install the requested app IDs.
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

# Install selected browsers from distro repositories when possible, otherwise Flatpak.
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

# Install ProtonUp-Qt from a distro repository or its Flatpak when unavailable.
install_protonup_qt() {
    local package=protonup-qt

    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi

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

# Install compatibility and performance tools selected alongside Steam.
install_steam_tools() {
    if [[ "$INSTALL_STEAM" != true ]]; then
        return
    fi

    case "$DISTRO" in
        ubuntu) install_available_packages gamemode wine64 winetricks protontricks ;;
        arch) install_available_packages gamemode wine winetricks protontricks ;;
        fedora) install_available_packages gamemode wine winetricks protontricks ;;
        opensuse) install_available_packages gamemode wine winetricks protontricks ;;
        void) install_available_packages gamemode wine winetricks protontricks ;;
    esac
}

# Install selected distro shell configs and append Void's runit service helpers.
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
        backup_existing_path "$FISH_CONFIG_DIR/config.fish"
        cp "$BASE_DIR/$fish_config" "$FISH_CONFIG_DIR/config.fish"
        copied_configs+=("$FISH_CONFIG_DIR/config.fish")
    fi
    if [[ "$INSTALL_BASH" == true ]]; then
        backup_existing_path "$HOME/.bashrc"
        cp "$BASE_DIR/$bash_config" "$HOME/.bashrc"
        copied_configs+=("$HOME/.bashrc")
    fi
    if [[ "$INSTALL_ZSH" == true ]]; then
        backup_existing_path "$HOME/.zshrc"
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

    if [[ "$DISTRO" == void ]]; then
        # Void profiles receive only runit-compatible service and status helpers.
        if [[ "$INSTALL_BASH" == true ]]; then
            cat >> "$HOME/.bashrc" <<'EOF'

# Restart only services enabled under runit's service directory.
restart_managed_service() {
    local service_name="$1"
    local runit_service="/var/service/$service_name"

    if [[ -e "$runit_service" ]]; then
        sudo sv restart "$runit_service"
    else
        printf 'Error: no enabled runit service at %s.\n' "$runit_service" >&2
        if command -v guinit >/dev/null 2>&1; then
            printf 'Use Guinit to inspect and manage available services.\n' >&2
            guinit
        fi
        return 1
    fi
}

hug() {
    restart_managed_service hugo
}

lanm() {
    restart_managed_service lan-mouse
}
EOF
        fi
        if [[ "$INSTALL_FISH" == true ]]; then
            # Use available runit service tools in place of journal viewing.
            cat >> "$FISH_CONFIG_DIR/config.fish" <<'EOF'

function jctl
    if command -q guinit
        if test (count $argv) -gt 0
            printf 'Journal filters are not supported by Guinit; opening its service view.\n' >&2
        end
        command guinit
    else if command -q sv; and test -d /var/service
        printf 'Runit has no system journal; showing service status. Use Guinit to inspect service logs.\n' >&2
        set -l runit_services /var/service/*
        if test (count $runit_services) -gt 0
            command sv status $runit_services
        else
            printf 'Error: no runit services are enabled under /var/service.\n' >&2
            return 1
        end
    else
        printf 'Error: no Guinit or runit service manager is available.\n' >&2
        return 127
    end
end
EOF
        fi
    fi

    # Start Fastfetch from the chosen shell's interactive startup path.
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

# Install the maintenance and file-organization utilities in ~/Scripts.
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

# Optionally install Starship prompt files for the shells selected above.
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
                    backup_existing_path "$CONFIG_DIR/starship_bash.toml"
                    cp "$BASE_DIR/starship_bash.toml" "$CONFIG_DIR/"
                fi
                if [[ "$INSTALL_ZSH" == true ]]; then
                    backup_existing_path "$CONFIG_DIR/starship_zsh.toml"
                    cp "$BASE_DIR/starship_zsh.toml" "$CONFIG_DIR/"
                fi
                if [[ "$INSTALL_FISH" == true ]]; then
                    backup_existing_path "$CONFIG_DIR/starship_fish.toml"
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

# Ask which supported distro is being configured and detect its release variant.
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

# Gather shell, terminal, default-shell, and config-copy preferences.
select_shells
select_terminal
select_default_shell
select_shell_config_copy
select_wallpapers
select_account_avatar
select_wifi_powersave_config
select_steam

if [[ "$DISTRO" == void && "$COPY_SHELL_CONFIGS" == true ]]; then
    printf 'Using runit-compatible service helpers for Void Linux.\n'
fi

# Prepare user config directories and copy the selected distro shell profiles.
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

# Install user scripts and prepare selected system configuration locations.
install_user_scripts

if [[ "$INSTALL_WALLPAPERS" == true ]]; then
    sudo mkdir -p /usr/share/wallpapers
fi

# Copy user terminal and Fastfetch configuration.
copy_fastfetch_config
if [[ "$TERMINAL" == kitty ]]; then
    mkdir -p "$CONFIG_DIR/kitty"
    backup_existing_path "$CONFIG_DIR/kitty/kitty.conf"
    cp "$BASE_DIR/kitty/kitty.conf" "$CONFIG_DIR/kitty/kitty.conf"
    sed -i -E "s|^[[:space:]]*shell[[:space:]].*|shell $DEFAULT_SHELL|" "$CONFIG_DIR/kitty/kitty.conf"
fi

if [[ "$INSTALL_WALLPAPERS" == true ]]; then
    sudo cp -r "$BASE_DIR/Wallpapers/Anime" /usr/share/wallpapers/
    sudo cp -r "$BASE_DIR/Wallpapers/Painted Landscapes" /usr/share/wallpapers/
    sudo cp -r "$BASE_DIR/Wallpapers/Video Games" /usr/share/wallpapers/
else
    echo "Skipping wallpaper installation."
fi
if [[ "$INSTALL_ACCOUNT_AVATAR" == true ]]; then
    sudo mkdir -p /var/lib/AccountsService/icons
    ACCOUNT_ICON_PATH="/var/lib/AccountsService/icons/$(id -un).png"
    backup_existing_path "$ACCOUNT_ICON_PATH" true
    sudo cp "$BASE_DIR/Account Avatars/avatar.png" "$ACCOUNT_ICON_PATH"
else
    echo "Skipping account avatar installation."
fi

backup_existing_path "$HOME/.tmux.conf"
cp "$BASE_DIR/tmux.conf" "$HOME/.tmux.conf"
if [[ "$INSTALL_WIFI_POWERSAVE_CONFIG" == true ]]; then
    if networkmanager_manages_wifi; then
        WIFI_POWERSAVE_BACKEND=networkmanager
        disable_legacy_iw_powersave_service
        remove_iw_wifi_powersave_udev_hook
        sudo mkdir -p /etc/NetworkManager/conf.d
        backup_existing_path /etc/NetworkManager/conf.d/default-wifi-powersave-on.conf true
        sudo cp "$BASE_DIR/default-wifi-powersave-on.conf" "/etc/NetworkManager/conf.d/default-wifi-powersave-on.conf"
        if ! sudo nmcli general reload conf; then
            printf 'Unable to reload NetworkManager configuration; reconnect Wi-Fi or restart NetworkManager to apply it.\n' >&2
        else
            printf 'Reloaded NetworkManager configuration; reconnect Wi-Fi to apply the setting to the active connection.\n'
        fi
    else
        networkmanager_status=$?
        if [[ "$networkmanager_status" == 2 ]]; then
            echo "Warning: unable to confirm NetworkManager Wi-Fi status; checking for another supported Wi-Fi manager." >&2
        else
            echo "NetworkManager is not managing a Wi-Fi device."
        fi
        if [[ ( "$DISTRO" == arch || "$DISTRO" == void ) ]] && wifi_interface_present; then
            if iwd_service_active; then
                IWD_WIFI_DRIVERS="$(wifi_driver_names)"
                if [[ -n "$IWD_WIFI_DRIVERS" ]]; then
                    WIFI_POWERSAVE_BACKEND=iwd
                    disable_legacy_iw_powersave_service
                    remove_iw_wifi_powersave_udev_hook
                    configure_iwd_wifi_powersave "$IWD_WIFI_DRIVERS"
                else
                    WIFI_POWERSAVE_BACKEND=iw
                    printf 'Unable to detect Wi-Fi driver names; using the udev-triggered iw setting.\n' >&2
                fi
            else
                WIFI_POWERSAVE_BACKEND=iw
            fi
            if [[ "$WIFI_POWERSAVE_BACKEND" == iw ]]; then
                echo "Using a udev-triggered iw hook for detected Wi-Fi interfaces."
            fi
        else
            echo "Skipping Wi-Fi power-saving override: no supported Wi-Fi setup was found."
        fi
    fi
else
    echo "Skipping Wi-Fi power-saving override."
fi
# Offer Starship configs separately from the shell startup files.
copy_starship_configs

# Install the distro's packages, fonts, and selected optional applications.
case "$DISTRO" in
    ubuntu)
        # Refresh APT, install the Ubuntu package set, and configure optional apps.
        echo "Running Ubuntu specific commands"
        sudo apt update
        packages=(fastfetch btop lsd duf qtpass trash-cli bat zoxide tealdeer tmux starship nyancat python3 curl unzip fontconfig fonts-noto-cjk)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        install_available_packages "${packages[@]}"
        install_ubuntu_steam
        install_firacode_nerd_font
        if [[ "$INSTALL_STEAM" == true ]]; then
            install_steam_tools
            install_protonup_qt
        fi
        install_selected_browsers
        setup_shared_tools
        ;;

    arch)
        # Upgrade and install Arch packages, then configure optional applications.
        echo "Running Arch Linux specific commands"
        prepare_arch_steam_repository
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide starship tmux tealdeer asciiquarium nyancat python curl ttf-firacode-nerd fontconfig noto-fonts-cjk)
        add_terminal_package
        add_iw_wifi_powersave_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        sudo pacman -Syu --noconfirm
        install_available_packages "${packages[@]}"
        install_arch_steam
        if [[ "$WIFI_POWERSAVE_BACKEND" == iw ]]; then
            install_iw_wifi_powersave_udev_hook
        elif [[ "$WIFI_POWERSAVE_BACKEND" == iwd ]]; then
            if ! sudo bash "$BASE_DIR/wifi-powersave-off.sh"; then
                printf 'Unable to apply the iw setting to current Wi-Fi interfaces.\n' >&2
            fi
        fi
        if [[ "$INSTALL_STEAM" == true ]]; then
            install_steam_tools
            install_protonup_qt
        fi
        install_selected_browsers
        setup_shared_tools
        fc-cache -fv
        ;;

    fedora)
        # Back up DNF settings, enable required repositories, then install Fedora packages.
        echo "Running Fedora specific commands"
        backup_existing_path /etc/dnf/dnf.conf true
        sudo cp "$BASE_DIR/dnf.conf" /etc/dnf/dnf.conf
        sudo dnf upgrade -y
        prepare_fedora_steam_repository
        sudo dnf copr enable -y atim/starship
        sudo dnf copr enable -y aquacash5/nerd-fonts
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide tldr tmux starship asciiquarium nyancat python3 curl fira-code-nerd-fonts fontconfig google-noto-sans-cjk-fonts)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        install_available_packages "${packages[@]}"
        install_fedora_steam
        if [[ "$INSTALL_STEAM" == true ]]; then
            install_steam_tools
            install_protonup_qt
        fi
        install_selected_browsers
        setup_shared_tools
        fc-cache -fv
        ;;

    opensuse)
        # Refresh Zypper repositories, install the openSUSE package set, and optional apps.
        echo "Running Opensuse specific commands"
        sudo zypper --non-interactive --gpg-auto-import-keys refresh
        sudo zypper --non-interactive update
        prepare_opensuse_steam_repository
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide starship tmux tldr python3 curl unzip fontconfig google-noto-sans-cjk-fonts)
        add_terminal_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        install_available_packages "${packages[@]}"
        install_opensuse_steam
        if [[ "$INSTALL_STEAM" == true ]]; then
            install_steam_tools
            install_protonup_qt
        fi
        install_firacode_nerd_font
        install_selected_browsers
        setup_shared_tools
        fc-cache -fv
        ;;

    void)
        # Update XBPS, enable Steam repositories when supported, and install Void packages.
        echo "Running Void Linux specific commands"
        sudo xbps-install -Syu -y
        prepare_void_steam_repositories
        packages=(lsd qtpass trash-cli fastfetch btop duf bat zoxide tealdeer tmux starship python3 curl unzip fontconfig font-firacode noto-fonts-cjk)
        add_terminal_package
        add_iw_wifi_powersave_package
        packages+=("${SHELL_PACKAGES[@]}")
        add_shell_config_packages
        install_available_packages "${packages[@]}"
        install_void_steam
        if [[ "$WIFI_POWERSAVE_BACKEND" == iw ]]; then
            install_iw_wifi_powersave_udev_hook
        elif [[ "$WIFI_POWERSAVE_BACKEND" == iwd ]]; then
            if ! sudo bash "$BASE_DIR/wifi-powersave-off.sh"; then
                printf 'Unable to apply the iw setting to current Wi-Fi interfaces.\n' >&2
            fi
        fi
        install_firacode_nerd_font
        if [[ "$INSTALL_STEAM" == true ]]; then
            install_steam_tools
            install_protonup_qt
        fi
        install_selected_browsers
        setup_shared_tools
        ;;

    *)
        echo "Unknown distribution"
        exit 1
        ;;

esac

# Apply the selected shell to Alacritty after package and configuration setup.
configure_alacritty

