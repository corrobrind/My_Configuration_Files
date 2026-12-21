#!/bin/bash

# Reapply the power-save setting periodically for newly created or reconfigured Wi-Fi interfaces.
while true; do
    if iw_output="$(iw dev)"; then
        while IFS= read -r interface; do
            [[ -n "$interface" ]] || continue
            if ! iw dev "$interface" set power_save off; then
                printf 'Unable to disable Wi-Fi power saving on %s.\n' "$interface" >&2
            fi
        done < <(awk '$1 == "Interface" { print $2 }' <<< "$iw_output")
    else
        printf 'Unable to list Wi-Fi interfaces with iw.\n' >&2
    fi
    sleep 60
done
