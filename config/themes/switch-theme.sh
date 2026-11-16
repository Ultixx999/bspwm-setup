#!/usr/bin/env bash
set -euo pipefail

THEMES_DIR="$HOME/.config/themes"

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <doom|marathon>"
    exit 1
fi

THEME="$1"

case "$THEME" in
    doom|marathon) ;;
    *)
        echo "Error: unsupported theme '$THEME'."
        echo "Available themes: doom, marathon"
        exit 1
        ;;
esac

THEME_DIR="$THEMES_DIR/$THEME"
COLORS_DIR="$THEME_DIR/colors"

if [[ ! -d "$THEME_DIR" ]]; then
    echo "Error: theme directory not found: $THEME_DIR"
    exit 1
fi

# Validate all required application palettes
for file in bspwm.sh polybar.ini rofi.rasi kitty.conf; do
    if [[ ! -f "$COLORS_DIR/$file" ]]; then
        echo "Error: missing palette: $COLORS_DIR/$file"
        exit 1
    fi
done

# Prepare atomic updates
TEMP_LINK="$THEMES_DIR/.active.$$"
TEMP_CURRENT="$THEMES_DIR/.current.$$"

cleanup() {
    rm -f "$TEMP_LINK" "$TEMP_CURRENT"
}
trap cleanup EXIT

ln -s "$THEME" "$TEMP_LINK"
printf '%s\n' "$THEME" > "$TEMP_CURRENT"

# Activate theme
mv -Tf "$TEMP_LINK" "$THEMES_DIR/active"
mv -f "$TEMP_CURRENT" "$THEMES_DIR/current"

# Apply BSPWM border colors
if command -v bspc >/dev/null 2>&1; then
    source "$THEMES_DIR/active/colors/bspwm.sh"
    bspc config focused_border_color "$focused_border"
    bspc config normal_border_color "$normal_border"
fi

# Restart Polybar
if pgrep -x polybar >/dev/null 2>&1; then
    "$HOME/.config/polybar/launch.sh"
fi

echo "Theme activated: $THEME"
