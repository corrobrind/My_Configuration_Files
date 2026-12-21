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
  --fstrim              Run fstrim manually when no active schedule is detected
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

read_root_crontab() {
    local output

    if output="$(sudo crontab -l 2>&1)"; then
        printf '%s\n' "$output"
        return 0
    fi
    if [[ "$output" == *"no crontab for root"* ]]; then
        return 0
    fi

    printf 'Warning: could not read the root crontab: %s\n' "$output" >&2
    return 1
}

fstrim_schedule_exists() {
    local schedule_file root_crontab

    for schedule_file in \
        /etc/crontab /etc/anacrontab /etc/cron.d/* \
        /etc/cron.hourly/* /etc/cron.daily/* /etc/cron.weekly/* /etc/cron.monthly/*; do
        [[ -f "$schedule_file" && -r "$schedule_file" ]] || continue
        if grep -Ev '^[[:space:]]*#' "$schedule_file" | grep -Eq '(^|[[:space:]/])fstrim([[:space:]]|$)'; then
            return 0
        fi
    done

    if command -v crontab >/dev/null 2>&1; then
        if ! root_crontab="$(read_root_crontab)"; then
            return 2
        fi
        if grep -Ev '^[[:space:]]*#' <<< "$root_crontab" | grep -Eq '(^|[[:space:]/])fstrim([[:space:]]|$)'; then
            return 0
        fi
    fi

    return 1
}

detect_init_system() {
    local init_name=""

    if [[ -d /run/systemd/system ]]; then
        printf 'systemd\n'
        return
    fi

    if [[ -r /proc/1/comm ]]; then
        IFS= read -r init_name < /proc/1/comm
    fi
    case "$init_name" in
        systemd)
            printf 'systemd\n'
            ;;
        runit|runit-init)
            printf 'runit\n'
            ;;
        *)
            if [[ -d /var/service ]] && command -v sv >/dev/null 2>&1; then
                printf 'runit\n'
            else
                printf 'unknown\n'
            fi
            ;;
    esac
}

cron_daemon_active() {
    local daemon_name init_system service_path service_status

    init_system="$(detect_init_system)"
    if [[ "$init_system" == runit ]]; then
        if ! command -v sv >/dev/null 2>&1; then
            return 1
        fi
        for service_path in /var/service/cron /var/service/crond /var/service/cronie /var/service/dcron /var/service/fcron; do
            [[ -e "$service_path" ]] || continue
            service_status="$(sv status "$service_path" 2>/dev/null || true)"
            if [[ "$service_status" == run:* ]]; then
                return 0
            fi
        done
        return 1
    fi

    if command -v pgrep >/dev/null 2>&1; then
        for daemon_name in cron crond dcron fcron; do
            if pgrep -x "$daemon_name" >/dev/null 2>&1; then
                return 0
            fi
        done
    fi

    return 1
}

install_runit_fstrim_schedule() {
    local fstrim_path root_crontab

    if ! cron_daemon_active; then
        printf 'Warning: no active cron service is available for weekly TRIM scheduling.\n' >&2
        return 1
    fi
    if ! command -v crontab >/dev/null 2>&1; then
        printf 'Warning: crontab is unavailable; cannot add the weekly TRIM schedule.\n' >&2
        return 1
    fi
    if ! fstrim_path="$(command -v fstrim)"; then
        printf 'Warning: fstrim is unavailable; cannot add the weekly TRIM schedule.\n' >&2
        return 1
    fi

    if ! root_crontab="$(read_root_crontab)"; then
        return 1
    fi
    if grep -Ev '^[[:space:]]*#' <<< "$root_crontab" | grep -Eq '(^|[[:space:]/])fstrim([[:space:]]|$)'; then
        return 0
    fi
    if ! {
        if [[ -n "$root_crontab" ]]; then
            printf '%s\n' "$root_crontab"
        fi
        printf '%s\n' '# Managed by maintenance.sh: weekly TRIM' "0 3 * * 0 $fstrim_path -v /"
    } | sudo crontab -; then
        printf 'Warning: failed to install the weekly root crontab schedule for fstrim.\n' >&2
        return 1
    fi

    echo "Added a weekly root crontab schedule for fstrim."
}

ASSUME_YES=false
CLEAN_CACHE=false
FSTRIM_OPT_IN=false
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
        --fstrim)
            FSTRIM_OPT_IN=true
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

trim_scheduled=false
if command -v systemctl >/dev/null 2>&1; then
    if trim_timer_output="$(systemctl list-timers --no-legend fstrim.timer)"; then
        if [[ "$trim_timer_output" == *fstrim.timer* ]]; then
            trim_scheduled=true
        fi
    else
        printf 'Warning: could not check fstrim.timer; manual TRIM will remain opt-in.\n' >&2
    fi
fi

schedule_check_failed=false
cron_schedule_found=false
if [[ "$trim_scheduled" == false ]]; then
    if fstrim_schedule_exists; then
        cron_schedule_found=true
        if cron_daemon_active; then
            trim_scheduled=true
            echo "A cron fstrim schedule is active; skipping manual TRIM."
        else
            printf 'Warning: a cron fstrim schedule exists, but no cron service is active; enable cron with runit/Guinit before relying on it.\n' >&2
        fi
    else
        schedule_check_status=$?
        if [[ "$schedule_check_status" == 2 ]]; then
            schedule_check_failed=true
        fi
    fi
fi

if [[ "$trim_scheduled" == false && "$cron_schedule_found" == false \
    && "$schedule_check_failed" == false && "$FSTRIM_OPT_IN" == false ]] \
    && [[ "$(detect_init_system)" == runit ]]; then
    if install_runit_fstrim_schedule; then
        if cron_daemon_active; then
            trim_scheduled=true
        else
            printf 'Warning: the weekly TRIM entry was installed, but cron is no longer active; TRIM remains opt-in.\n' >&2
        fi
    fi
fi

if [[ "$trim_scheduled" == true ]]; then
    echo "A scheduled fstrim job is available; skipping manual TRIM."
elif [[ "$FSTRIM_OPT_IN" == true ]]; then
    echo "No active fstrim schedule detected; running requested manual TRIM."
    sudo fstrim -v /
else
    echo "No active fstrim schedule detected; skipping TRIM. Use --fstrim to run it manually."
fi

echo "Maintenance complete!"
