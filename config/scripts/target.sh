#!/usr/bin/env bash

json="$HOME/.target.json"

if [[ ! -f "$json" ]] || [[ "$(jq '.target // null' "$json")" == "null" ]]; then
    exit 0
fi

target="什"

ip_target=$(jq -r \
    --argjson id "$(jq '.target | tonumber' "$json")" \
    '.items[] | select(.id == $id) | .target' "$json")

if [[ -n "$ip_target" && "$ip_target" != "null" ]]; then
    echo "%{F#ffffff}${target}%{F#ffffff} $ip_target"
fi
