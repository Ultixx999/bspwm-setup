#!/usr/bin/env bash

set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"

type_ip() {
    local ip="$1"

    if [[ -z "$ip" ]]; then
        echo "Error: no IP address found." >&2
        exit 1
    fi

    sleep 0.3
    xdotool type --clearmodifiers --delay 0 "$ip"
}

get_vpn_ip() {
    local iface

    iface=$(ip -o link show | awk -F': ' '{print $2}' |
        grep -m1 -E '^(tun|wg|tap)' || true)

    [[ -z "$iface" ]] && return 1

    ip -o -4 addr show dev "$iface" scope global |
        awk 'NR == 1 {split($4, a, "/"); print a[1]}'
}

get_local_ip() {
    local iface

    iface=$(ip route get 1.1.1.1 |
        awk '{for (i=1; i<=NF; i++) if ($i == "dev") {print $(i+1); exit}}')

    [[ -z "$iface" ]] && return 1

    ip -o -4 addr show dev "$iface" scope global |
        awk 'NR == 1 {split($4, a, "/"); print a[1]}'
}

case "${1:-}" in
    --myip)
        ip=$(get_vpn_ip || get_local_ip || true)
        type_ip "$ip"
        ;;

    --target)
        json="$HOME/.target.json"

        [[ -f "$json" ]] || {
            echo "Error: target file not found." >&2
            exit 1
        }

        id=$(jq -er '.target | tonumber' "$json")
        target=$(jq -er --argjson id "$id" \
            '.items[] | select(.id == $id) | .target' "$json")

        ip=$(grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' <<< "$target" |
            head -n1 || true)

        type_ip "$ip"
        ;;

    *)
        echo "Usage: $0 --myip | --target" >&2
        exit 1
        ;;
esac
