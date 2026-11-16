#!/usr/bin/env bash

killall -q polybar || true

while pgrep -u "$UID" -x polybar >/dev/null; do
    sleep 0.2
done

polybar -q top -c "$HOME/.config/polybar/themes/Shapes/config.ini" &
