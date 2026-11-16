#!/usr/bin/env bash

set -Eeuo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"
WALLPAPER_DIR="$HOME/.Wallpaper"

TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$HOME/.config-backups/bspwm-setup-$TIMESTAMP"
BACKUP_CREATED=false

echo "======================================"
echo "       BSPWM Setup Installer"
echo "======================================"
echo
echo "Repository: $REPO_DIR"
echo

# Verify repository structure
if [[ ! -d "$REPO_DIR/config" ||
      ! -f "$REPO_DIR/wallpapers/doom.png" ||
      ! -f "$REPO_DIR/bin/settarget" ]]; then
    echo "[ERROR] Invalid repository structure."
    exit 1
fi

# Required dependencies
REQUIRED_COMMANDS=(
    bspwm sxhkd bspc polybar picom rofi kitty zsh
    feh dunst wmname xsetroot
    ip jq xdotool xclip scrot magick
    notify-send dunstify
    pgrep pkill killall
    systemctl wpctl
    xdg-open
)

MISSING=()

echo "[1/5] Checking dependencies..."

for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        MISSING+=("$cmd")
    fi
done

if ((${#MISSING[@]})); then
    echo
    echo "[WARNING] Missing dependencies:"
    printf '  - %s\n' "${MISSING[@]}"
    echo
    echo "Some desktop features may not work until these are installed."
else
    echo "All checked dependencies are available."
fi

# Back up only the exact paths managed by this installer
backup_path() {
    local source="$1"
    local relative="$2"

    if [[ -e "$source" || -L "$source" ]]; then
        local destination="$BACKUP_DIR/$relative"

        mkdir -p "$(dirname "$destination")"
        mv "$source" "$destination"

        BACKUP_CREATED=true
        echo "[BACKUP] $source"
    fi
}

# Install one file, preserving its source permissions
install_file() {
    local source="$1"
    local destination="$2"
    local relative="$3"

    mkdir -p "$(dirname "$destination")"
    backup_path "$destination" "$relative"
    cp -a "$source" "$destination"

    echo "[INSTALL] $destination"
}

echo
echo "[2/5] Backing up and installing configurations..."

# BSPWM
install_file "$REPO_DIR/config/bspwm/bspwmrc" \
    "$CONFIG_DIR/bspwm/bspwmrc" "config/bspwm/bspwmrc"

install_file "$REPO_DIR/config/bspwm/config.sh" \
    "$CONFIG_DIR/bspwm/config.sh" "config/bspwm/config.sh"

# SXHKD
install_file "$REPO_DIR/config/sxhkd/sxhkdrc" \
    "$CONFIG_DIR/sxhkd/sxhkdrc" "config/sxhkd/sxhkdrc"

# Polybar
install_file "$REPO_DIR/config/polybar/launch.sh" \
    "$CONFIG_DIR/polybar/launch.sh" "config/polybar/launch.sh"

install_file "$REPO_DIR/config/polybar/themes/Shapes/config.ini" \
    "$CONFIG_DIR/polybar/themes/Shapes/config.ini" \
    "config/polybar/themes/Shapes/config.ini"

install_file "$REPO_DIR/config/polybar/themes/Shapes/modules.ini" \
    "$CONFIG_DIR/polybar/themes/Shapes/modules.ini" \
    "config/polybar/themes/Shapes/modules.ini"

# Picom
install_file "$REPO_DIR/config/picom/picom-vm.conf" \
    "$CONFIG_DIR/picom/picom-vm.conf" "config/picom/picom-vm.conf"

# Rofi
for item in \
    application/apps.rasi \
    power_menu/power \
    power_menu/power.rasi \
    screenshot/screenshot \
    screenshot/config.rasi \
    wallpaper/WallSelect \
    wallpaper/config.rasi; do

    install_file "$REPO_DIR/config/rofi/$item" \
        "$CONFIG_DIR/rofi/$item" "config/rofi/$item"
done

# Kitty
install_file "$REPO_DIR/config/kitty/kitty.conf" \
    "$CONFIG_DIR/kitty/kitty.conf" "config/kitty/kitty.conf"

# Scripts
for item in network/copy_ip.sh network/vpn.sh target.sh; do
    install_file "$REPO_DIR/config/scripts/$item" \
        "$CONFIG_DIR/scripts/$item" "config/scripts/$item"
done

echo
echo "[3/5] Installing Doom theme..."

for item in \
    bspwm.sh \
    kitty.conf \
    polybar.ini \
    rofi.rasi; do

    install_file "$REPO_DIR/config/themes/doom/colors/$item" \
        "$CONFIG_DIR/themes/doom/colors/$item" \
        "config/themes/doom/colors/$item"
done

install_file "$REPO_DIR/config/themes/switch-theme.sh" \
    "$CONFIG_DIR/themes/switch-theme.sh" \
    "config/themes/switch-theme.sh"

# Back up and recreate runtime theme state
backup_path "$CONFIG_DIR/themes/active" "runtime/themes/active"
backup_path "$CONFIG_DIR/themes/current" "runtime/themes/current"
backup_path "$CONFIG_DIR/kitty/theme.conf" "runtime/kitty/theme.conf"

ln -s doom "$CONFIG_DIR/themes/active"
printf '%s\n' "doom" > "$CONFIG_DIR/themes/current"

ln -s "$CONFIG_DIR/themes/active/colors/kitty.conf" \
    "$CONFIG_DIR/kitty/theme.conf"

echo "[OK] Doom theme activated."

echo
echo "[4/5] Installing wallpaper..."

install_file "$REPO_DIR/wallpapers/doom.png" \
    "$WALLPAPER_DIR/doom.png" "wallpapers/doom.png"

install_file "$REPO_DIR/wallpapers/doom.png" \
    "$WALLPAPER_DIR/AppliedWallpaper.png" \
    "wallpapers/AppliedWallpaper.png"

echo
echo "[5/5] Optional system-wide utility"

read -r -p "Install settarget in /usr/local/bin? [y/N] " answer

if [[ "$answer" =~ ^[Yy]$ ]]; then
    sudo install -Dm755 "$REPO_DIR/bin/settarget" \
        /usr/local/bin/settarget
    echo "[OK] settarget installed."
else
    echo "[SKIP] settarget was not installed."
fi

echo
echo "======================================"
echo "       Installation completed"
echo "======================================"

if [[ "$BACKUP_CREATED" == true ]]; then
    echo "Previous files backed up to:"
    echo "$BACKUP_DIR"
fi

echo
echo "Restart your session to load the new desktop configuration."
echo "Review any missing dependencies before using all features."
