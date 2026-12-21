#!/usr/bin/env bash
set -euo pipefail

apply_interface() {
    local interface="$1"

    if ! iw dev "$interface" info >/dev/null 2>&1; then
        return 0
    fi
    if ! iw dev "$interface" set power_save off; then
        printf 'Unable to disable Wi-Fi power saving on %s.\n' "$interface" >&2
        return 1
    fi
}

if (($# > 1)); then
    printf 'Usage: %s [interface]\n' "$0" >&2
    exit 2
fi

if (($# == 1)); then
    apply_interface "$1"
    exit
fi

if ! iw_output="$(iw dev)"; then
    printf 'Unable to list Wi-Fi interfaces with iw.\n' >&2
    exit 1
fi

status=0
while IFS= read -r interface; do
    [[ -n "$interface" ]] || continue
    if ! apply_interface "$interface"; then
        status=1
    fi
done < <(awk '$1 == "Interface" { print $2 }' <<< "$iw_output")
exit "$status"
