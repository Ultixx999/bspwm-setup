#!/usr/bin/env bash

interface=$(ip -o -4 addr show |
    awk '$2 ~ /^(tun|wg|tap)/ {
        print $2
        exit
    }')

if [[ -n "$interface" ]]; then
    address=$(ip -o -4 addr show dev "$interface" |
        awk '{split($4,a,"/"); print a[1]; exit}')
    printf 'VPN: %s %s\n' "$interface" "$address"
else
    printf 'VPN: OFF\n'
fi
