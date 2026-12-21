#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<EOF
Usage: ${0##*/} [OPTIONS] [<ubuntu|arch|fedora|opensuse|void>]
Options:
  --yes                 Automatically confirm package-manager prompts
  --clean-cache         Clean package caches after upgrading
  --journal-days DAYS   Keep journal logs for DAYS (default: 30; 0 disables vacuuming)
  --health-check DEVICE Report SMART/NVMe health for the specified device
  -h, --help            Show this help
Distro defaults to the value configured by sysconfig.sh; otherwise it is required.
EOF
}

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

ASSUME_YES=false
CLEAN_CACHE=false
JOURNAL_DAYS=30
HEALTH_DEVICE=""
DEFAULT_DISTRO=""
DISTRO=""

while (($#)); do
    case "$1" in
        --yes)
            ASSUME_YES=true
            ;;
        --clean-cache)
            CLEAN_CACHE=true
            ;;
        --journal-days)
            if (($# < 2)); then
                usage >&2
                exit 2
            fi
            JOURNAL_DAYS="$2"
            shift
            ;;
        --health-check)
            if (($# < 2)); then
                usage >&2
                exit 2
            fi
            HEALTH_DEVICE="$2"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            usage >&2
            exit 2
            ;;
        *)
            if [[ -n "$DISTRO" ]]; then
                usage >&2
                exit 2
            fi
            DISTRO="$1"
            ;;
    esac
    shift
done

DISTRO="${DISTRO:-$DEFAULT_DISTRO}"

if [[ ! "$JOURNAL_DAYS" =~ ^(0|[1-9][0-9]*)$ ]]; then
    printf 'Error: journal retention must be a non-negative whole number of days: %s\n' "$JOURNAL_DAYS" >&2
    exit 2
fi

case "$DISTRO" in
    ubuntu|arch|fedora|opensuse|void)
        ;;
    "")
        usage >&2
        exit 2
        ;;
    *)
        printf 'Unknown distribution: %s\n' "$DISTRO" >&2
        exit 2
        ;;
esac

OPENSUSE_VARIANT=""
if [[ "$DISTRO" == opensuse ]]; then
    if ! OPENSUSE_VARIANT="$(detect_opensuse_variant)"; then
        exit 1
    fi
fi

if [[ -n "$HEALTH_DEVICE" ]]; then
    if ! command -v smartctl >/dev/null 2>&1; then
        printf 'Error: smartctl is required for the requested health check.\n' >&2
        exit 1
    fi
    if [[ ! -b "$HEALTH_DEVICE" ]]; then
        printf 'Error: health-check device is not a block device: %s\n' "$HEALTH_DEVICE" >&2
        exit 1
    fi
    echo "Reading SMART/NVMe health and wear indicators for $HEALTH_DEVICE..."
    sudo smartctl -H -A "$HEALTH_DEVICE"
fi

apt_confirmation=()
pacman_confirmation=()
dnf_confirmation=()
zypper_confirmation=()
xbps_confirmation=()
flatpak_confirmation=()
if [[ "$ASSUME_YES" == true ]]; then
    apt_confirmation=(-y)
    pacman_confirmation=(--noconfirm)
    dnf_confirmation=(-y)
    zypper_confirmation=(--non-interactive)
    xbps_confirmation=(-y)
    flatpak_confirmation=(-y)
fi

echo "Running $DISTRO system maintenance..."

case "$DISTRO" in
    ubuntu)
        sudo apt update
        sudo apt full-upgrade "${apt_confirmation[@]}"
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update "${flatpak_confirmation[@]}"
        fi
        sudo apt autoremove --purge "${apt_confirmation[@]}"
        if [[ "$CLEAN_CACHE" == true ]]; then
            sudo apt clean
        fi
        ;;
    arch)
        sudo pacman -Syu "${pacman_confirmation[@]}"
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update "${flatpak_confirmation[@]}"
        fi
        if [[ "$CLEAN_CACHE" == true ]]; then
            sudo pacman -Sc "${pacman_confirmation[@]}"
        fi
        ;;
    fedora)
        sudo dnf upgrade --refresh "${dnf_confirmation[@]}"
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update "${flatpak_confirmation[@]}"
        fi
        if [[ "$CLEAN_CACHE" == true ]]; then
            sudo dnf clean all
        fi
        ;;
    opensuse)
        sudo zypper "${zypper_confirmation[@]}" refresh
        if [[ "$OPENSUSE_VARIANT" == Tumbleweed ]]; then
            sudo zypper "${zypper_confirmation[@]}" dup
        else
            sudo zypper "${zypper_confirmation[@]}" up
        fi
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update "${flatpak_confirmation[@]}"
        fi
        if [[ "$CLEAN_CACHE" == true ]]; then
            sudo zypper "${zypper_confirmation[@]}" clean --all
        fi
        ;;
    void)
        sudo xbps-install -Syu "${xbps_confirmation[@]}"
        if command -v flatpak >/dev/null 2>&1; then
            flatpak update "${flatpak_confirmation[@]}"
        fi
        if [[ "$CLEAN_CACHE" == true ]]; then
            sudo xbps-remove -O
        fi
        ;;
esac

if [[ "$JOURNAL_DAYS" == 0 ]]; then
    echo "Skipping journal vacuuming."
elif command -v journalctl >/dev/null 2>&1; then
    sudo journalctl --vacuum-time="${JOURNAL_DAYS}d"
else
    echo "Skipping journal vacuuming; journalctl is unavailable."
fi

trim_timer_active=false
if command -v systemctl >/dev/null 2>&1; then
    if trim_timer_output="$(systemctl list-timers --no-legend fstrim.timer)"; then
        if [[ "$trim_timer_output" == *fstrim.timer* ]]; then
            trim_timer_active=true
        fi
    else
        printf 'Warning: could not check fstrim.timer; running manual TRIM.\n' >&2
    fi
fi

if [[ "$trim_timer_active" == true ]]; then
    echo "The systemd fstrim.timer is scheduled; skipping manual TRIM."
else
    sudo fstrim -v /
fi

echo "Maintenance complete!"
