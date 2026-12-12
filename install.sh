#!/usr/bin/env bash

set -Eeuo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"
WALLPAPER_DIR="$HOME/.Wallpaper"

TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$HOME/.config-backups/bspwm-setup-$TIMESTAMP"
BACKUP_CREATED=false

SKIP_PACKAGES=false
INSTALL_SHELL_CUSTOMIZATION=false

# --------------------------------------------------
# Arguments
# --------------------------------------------------

show_help() {
    cat <<EOF
BSPWM Setup Installer

Usage:
    ./install.sh [OPTIONS]

Options:
    --help              Show this help message
    --skip-packages     Skip APT dependency installation

Examples:
    ./install.sh
    ./install.sh --skip-packages
EOF
}

while (($#)); do
    case "$1" in
        --help|-h)
            show_help
            exit 0
            ;;
        --skip-packages)
            SKIP_PACKAGES=true
            ;;
        *)
            echo "[ERROR] Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
    shift
done

# --------------------------------------------------
# Package dependencies
# --------------------------------------------------

REQUIRED_PACKAGES=(
    bspwm
    sxhkd
    polybar
    picom
    rofi
    kitty
    dunst
    feh
    suckless-tools
    zsh
    jq
    xdotool
    xclip
    scrot
    imagemagick
    libnotify-bin
    x11-xserver-utils
    iproute2
    xdg-utils
    procps
    psmisc
    wireplumber
    fontconfig
)

OPTIONAL_SHELL_PACKAGES=(
    zsh-syntax-highlighting
    zsh-autosuggestions
    fzf
    lsd
    bat
    scrub
    git
    file
)

REQUIRED_COMMANDS=(
    bspwm
    bspc
    sxhkd
    polybar
    picom
    rofi
    kitty
    zsh
    feh
    dunst
    dunstify
    wmname
    xsetroot
    ip
    jq
    xdotool
    xclip
    scrot
    magick
    notify-send
    pgrep
    pkill
    killall
    systemctl
    wpctl
    xdg-open
    fc-cache
)

# --------------------------------------------------
# Header
# --------------------------------------------------

echo "======================================"
echo "       BSPWM Setup Installer"
echo "======================================"
echo
echo "Repository: $REPO_DIR"
echo "User:       $USER"
echo

# --------------------------------------------------
# Stage 1: Preflight
# --------------------------------------------------

echo "[1/8] Checking installation environment..."

if [[ "$EUID" -eq 0 ]]; then
    echo "[ERROR] Do not run this installer as root."
    echo "Run it as your normal user. The installer uses sudo when needed."
    exit 1
fi

if [[ ! -f /etc/os-release ]]; then
    echo "[ERROR] Cannot identify the operating system."
    exit 1
fi

source /etc/os-release

if [[ "$ID" != "kali" &&
      " ${ID_LIKE:-} " != *" debian "* ]]; then
    echo "[ERROR] This installer supports Kali Linux and Debian-based systems."
    exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
    echo "[ERROR] APT is not available."
    exit 1
fi

if ! command -v sudo >/dev/null 2>&1; then
    echo "[ERROR] sudo is required."
    exit 1
fi

REQUIRED_FILES=(
    config/bspwm/bspwmrc
    config/bspwm/config.sh
    config/sxhkd/sxhkdrc
    config/polybar/launch.sh
    config/polybar/themes/Shapes/config.ini
    config/polybar/themes/Shapes/modules.ini
    config/picom/picom-vm.conf
    config/kitty/kitty.conf
    config/themes/switch-theme.sh
    config/themes/doom/colors/bspwm.sh
    config/themes/doom/colors/kitty.conf
    config/themes/doom/colors/polybar.ini
    config/themes/doom/colors/rofi.rasi
    config/scripts/network/copy_ip.sh
    config/scripts/network/vpn.sh
    config/scripts/target.sh
    bin/settarget
    wallpapers/doom.png
    fonts/iosevka/iosevka_nerd_font.ttf
    fonts/font-awesome/fa-6.7.2-solid-900.ttf
    fonts/hack/HackNerdFont-Regular.ttf
    fonts/hack/HackNerdFont-Bold.ttf
    fonts/hack/HackNerdFont-Italic.ttf
    fonts/hack/HackNerdFont-BoldItalic.ttf
    fonts/hack/HackNerdFontMono-Regular.ttf
    fonts/hack/HackNerdFontMono-Bold.ttf
    fonts/hack/HackNerdFontMono-Italic.ttf
    fonts/hack/HackNerdFontMono-BoldItalic.ttf
    fonts/hack/HackNerdFontPropo-Regular.ttf
    fonts/hack/HackNerdFontPropo-Bold.ttf
    fonts/hack/HackNerdFontPropo-Italic.ttf
    fonts/hack/HackNerdFontPropo-BoldItalic.ttf
    config/zsh/.zshrc
    config/zsh/.p10k.zsh
)

for file in "${REQUIRED_FILES[@]}"; do
    if [[ ! -f "$REPO_DIR/$file" ]]; then
        echo "[ERROR] Required repository file missing: $file"
        exit 1
    fi
done

echo "[OK] Environment and repository structure verified."

echo
echo "Optional terminal and shell customization"
echo "This includes:"
echo "  - Hack Nerd Font"
echo "  - Kitty configuration"
echo "  - Oh My Zsh"
echo "  - Powerlevel10k"
echo "  - Zsh syntax highlighting and autosuggestions"
echo "  - Custom Zsh configuration"
echo

read -r -p "Install terminal and shell customization? [y/N] " answer

if [[ "$answer" =~ ^[Yy]$ ]]; then
    INSTALL_SHELL_CUSTOMIZATION=true
    REQUIRED_PACKAGES+=("${OPTIONAL_SHELL_PACKAGES[@]}")
    echo "[OK] Terminal and shell customization selected."
else
    echo "[SKIP] Terminal and shell customization declined."
fi

# --------------------------------------------------
# Stage 2: Dependencies
# --------------------------------------------------

echo
echo "[2/8] Installing system dependencies..."

if [[ "$SKIP_PACKAGES" == false ]]; then

    echo "Requesting sudo privileges..."

    sudo -v

    echo "Updating APT package lists..."
    sudo apt-get update

    echo
    echo "Installing required packages..."

    sudo apt-get install -y "${REQUIRED_PACKAGES[@]}"

    echo "[OK] Package installation completed."

else
    echo "[SKIP] APT installation skipped."
fi

# --------------------------------------------------
# Stage 3: Dependency verification
# --------------------------------------------------

echo
echo "[3/8] Verifying required commands..."

MISSING=()

for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        MISSING+=("$cmd")
    fi
done

if ((${#MISSING[@]})); then
    echo
    echo "[ERROR] Required commands are missing:"
    printf '  - %s\n' "${MISSING[@]}"
    echo
    echo "Installation cannot continue."
    exit 1
fi

echo "[OK] All required commands are available."

# Verify BSPWM login session
if [[ ! -f /usr/share/xsessions/bspwm.desktop ]]; then
    echo "[ERROR] BSPWM login session entry was not found."
    exit 1
fi

echo "[OK] BSPWM login session is available."

# --------------------------------------------------
# Backup functions
# --------------------------------------------------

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

# --------------------------------------------------
# Configuration installation
# --------------------------------------------------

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
echo "[4/8] Installing desktop configurations..."

# BSPWM
install_file "$REPO_DIR/config/bspwm/bspwmrc" \
    "$CONFIG_DIR/bspwm/bspwmrc" "config/bspwm/bspwmrc"

install_file "$REPO_DIR/config/bspwm/config.sh" \
    "$CONFIG_DIR/bspwm/config.sh" "config/bspwm/config.sh"

# Ensure BSPWM startup script is executable
chmod +x "$CONFIG_DIR/bspwm/bspwmrc"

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

chmod +x "$CONFIG_DIR/polybar/launch.sh"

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

chmod +x \
    "$CONFIG_DIR/rofi/power_menu/power" \
    "$CONFIG_DIR/rofi/screenshot/screenshot" \
    "$CONFIG_DIR/rofi/wallpaper/WallSelect"

# Kitty
if [[ "$INSTALL_SHELL_CUSTOMIZATION" == true ]]; then
    install_file "$REPO_DIR/config/kitty/kitty.conf" \
        "$CONFIG_DIR/kitty/kitty.conf" "config/kitty/kitty.conf"
else
    echo "[SKIP] Kitty configuration installation declined."
fi

# --------------------------------------------------
# Zsh and Powerlevel10k (optional)
# --------------------------------------------------

if [[ "$INSTALL_SHELL_CUSTOMIZATION" == true ]]; then

    echo
    echo "[INFO] Installing Zsh customization..."

    # Install Oh My Zsh if it does not already exist.
    if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
        echo "[INFO] Installing Oh My Zsh..."

        git clone --depth=1 \
            https://github.com/ohmyzsh/ohmyzsh.git \
            "$HOME/.oh-my-zsh"
    else
        echo "[INFO] Oh My Zsh already exists; keeping existing installation."
    fi

    # Install Powerlevel10k if it does not already exist.
    if [[ ! -d "$HOME/.oh-my-zsh/custom/themes/powerlevel10k" ]]; then
        echo "[INFO] Installing Powerlevel10k..."

        git clone --depth=1 \
            https://github.com/romkatv/powerlevel10k.git \
            "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
    else
        echo "[INFO] Powerlevel10k already exists; keeping existing installation."
    fi

    # Install project-managed Zsh configuration.
    install_file "$REPO_DIR/config/zsh/.zshrc" \
        "$HOME/.zshrc" "zsh/.zshrc"

    install_file "$REPO_DIR/config/zsh/.p10k.zsh" \
        "$HOME/.p10k.zsh" "zsh/.p10k.zsh"

    echo "[OK] Zsh customization installed."

else
    echo "[SKIP] Zsh customization installation declined."
fi

# Scripts
for item in network/copy_ip.sh network/vpn.sh target.sh; do

    install_file "$REPO_DIR/config/scripts/$item" \
        "$CONFIG_DIR/scripts/$item" "config/scripts/$item"
done

chmod +x \
    "$CONFIG_DIR/scripts/network/copy_ip.sh" \
    "$CONFIG_DIR/scripts/network/vpn.sh" \
    "$CONFIG_DIR/scripts/target.sh"

# --------------------------------------------------
# Fonts
# --------------------------------------------------

echo
echo "[INFO] Installing fonts..."

FONT_DIR="$HOME/.local/share/fonts/bspwm-setup"

# Iosevka Nerd Font (required by Polybar)
install -Dm644 \
    "$REPO_DIR/fonts/iosevka/iosevka_nerd_font.ttf" \
    "$FONT_DIR/iosevka/iosevka_nerd_font.ttf"

# Font Awesome 6 Free Solid (required by Polybar)
install -Dm644 \
    "$REPO_DIR/fonts/font-awesome/fa-6.7.2-solid-900.ttf" \
    "$FONT_DIR/font-awesome/fa-6.7.2-solid-900.ttf"

# Hack Nerd Font (optional, used by Kitty)
if [[ "$INSTALL_SHELL_CUSTOMIZATION" == true ]]; then
    mkdir -p "$FONT_DIR/hack"

    cp -a "$REPO_DIR/fonts/hack/." "$FONT_DIR/hack/"

    echo "[OK] Hack Nerd Font installed."
fi

# Refresh font cache
fc-cache -f

# Verify required font families
echo "[INFO] Verifying installed fonts..."

IOSEVKA_FAMILY="$(fc-match -f '%{family}' 'Iosevka Nerd Font')"
FA_FAMILY="$(fc-match -f '%{family}' 'Font Awesome 6 Free Solid')"

if [[ "$IOSEVKA_FAMILY" != *"Iosevka"* ]]; then
    echo "[ERROR] Iosevka Nerd Font was not detected correctly."
    exit 1
fi

if [[ "$FA_FAMILY" != *"Font Awesome 6 Free Solid"* ]]; then
    echo "[ERROR] Font Awesome 6 Free Solid was not detected correctly."
    exit 1
fi

echo "[OK] Iosevka Nerd Font: $IOSEVKA_FAMILY"
echo "[OK] Font Awesome: $FA_FAMILY"

if [[ "$INSTALL_SHELL_CUSTOMIZATION" == true ]]; then
    HACK_FAMILY="$(fc-match -f '%{family}' 'Hack Nerd Font')"

    if [[ "$HACK_FAMILY" != *"Hack Nerd Font"* ]]; then
        echo "[ERROR] Hack Nerd Font was not detected correctly."
        exit 1
    fi

    echo "[OK] Hack Nerd Font: $HACK_FAMILY"
fi

echo "[OK] Required fonts installed."

# --------------------------------------------------
# Stage 5: Doom theme
# --------------------------------------------------

echo
echo "[5/8] Installing Doom theme..."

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

chmod +x "$CONFIG_DIR/themes/switch-theme.sh"

mkdir -p "$CONFIG_DIR/kitty"

# Back up existing runtime theme state
backup_path "$CONFIG_DIR/themes/active" "runtime/themes/active"
backup_path "$CONFIG_DIR/themes/current" "runtime/themes/current"
backup_path "$CONFIG_DIR/kitty/theme.conf" "runtime/kitty/theme.conf"

# Activate Doom
ln -s doom "$CONFIG_DIR/themes/active"

printf '%s\n' "doom" > "$CONFIG_DIR/themes/current"

ln -s "$CONFIG_DIR/themes/active/colors/kitty.conf" \
    "$CONFIG_DIR/kitty/theme.conf"

echo "[OK] Doom theme activated."

# --------------------------------------------------
# Stage 6: Wallpaper
# --------------------------------------------------

echo
echo "[6/8] Installing wallpaper..."

install_file "$REPO_DIR/wallpapers/doom.png" \
    "$WALLPAPER_DIR/doom.png" "wallpapers/doom.png"

install_file "$REPO_DIR/wallpapers/doom.png" \
    "$WALLPAPER_DIR/AppliedWallpaper.png" \
    "wallpapers/AppliedWallpaper.png"

# --------------------------------------------------
# Stage 7: Optional utility
# --------------------------------------------------

echo
echo "[7/8] Optional system-wide utility"

read -r -p "Install settarget in /usr/local/bin? [y/N] " answer

if [[ "$answer" =~ ^[Yy]$ ]]; then

    sudo install -Dm755 "$REPO_DIR/bin/settarget" \
        /usr/local/bin/settarget

    echo "[OK] settarget installed."

else
    echo "[SKIP] settarget was not installed."
fi

# --------------------------------------------------
# Stage 8: Final verification
# --------------------------------------------------

echo
echo "[8/8] Final installation checks..."

CHECK_FAILED=false

for path in \
    "$CONFIG_DIR/bspwm/bspwmrc" \
    "$CONFIG_DIR/sxhkd/sxhkdrc" \
    "$CONFIG_DIR/polybar/launch.sh" \
    "$CONFIG_DIR/picom/picom-vm.conf" \
    "$CONFIG_DIR/rofi" \
    "$CONFIG_DIR/themes/active" \
    "$CONFIG_DIR/themes/current" \
    "$CONFIG_DIR/kitty/theme.conf" \
    "$WALLPAPER_DIR/doom.png" \
    "$WALLPAPER_DIR/AppliedWallpaper.png"; do

    if [[ ! -e "$path" ]]; then
        echo "[ERROR] Missing: $path"
        CHECK_FAILED=true
    fi
done

if [[ "$INSTALL_SHELL_CUSTOMIZATION" == true &&
      ! -f "$CONFIG_DIR/kitty/kitty.conf" ]]; then
    echo "[ERROR] Missing: $CONFIG_DIR/kitty/kitty.conf"
    CHECK_FAILED=true
fi

# Verify optional terminal and shell customization.
if [[ "$INSTALL_SHELL_CUSTOMIZATION" == true ]]; then

    echo
    echo "[INFO] Verifying Zsh customization..."

    for path in \
        "$HOME/.zshrc" \
        "$HOME/.p10k.zsh" \
        "$HOME/.oh-my-zsh/oh-my-zsh.sh" \
        "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"; do

        if [[ ! -e "$path" ]]; then
            echo "[ERROR] Missing: $path"
            CHECK_FAILED=true
        fi
    done

    if ! zsh -n "$HOME/.zshrc"; then
        echo "[ERROR] Zsh configuration has syntax errors."
        CHECK_FAILED=true
    else
        echo "[OK] Zsh configuration syntax verified."
    fi

    if ! zsh -n "$HOME/.p10k.zsh"; then
        echo "[ERROR] Powerlevel10k configuration has syntax errors."
        CHECK_FAILED=true
    else
        echo "[OK] Powerlevel10k configuration syntax verified."
    fi

fi

if [[ "$CHECK_FAILED" == true ]]; then
    echo "[ERROR] Some installation checks failed."
    exit 1
fi

echo "[OK] Configuration files verified."
echo "[OK] Doom theme verified."
echo "[OK] Wallpaper verified."
echo "[OK] BSPWM session verified."

# --------------------------------------------------
# Completion
# --------------------------------------------------

echo
echo "======================================"
echo "       Installation completed"
echo "======================================"

if [[ "$BACKUP_CREATED" == true ]]; then
    echo
    echo "Previous files backed up to:"
    echo "$BACKUP_DIR"
fi

echo
echo "BSPWM is now available as a login session."
echo
echo "To start using it:"
echo "  1. Log out of your current desktop."
echo "  2. At LightDM, open the session selector."
echo "  3. Select BSPWM."
echo "  4. Log in again."
echo
echo "XFCE remains available as before."
echo
echo "Restart your session to load the new configuration."
