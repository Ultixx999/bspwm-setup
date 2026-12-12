# --------------------------------------------------
# Powerlevel10k instant prompt
# --------------------------------------------------

if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
    source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# --------------------------------------------------
# Oh My Zsh
# --------------------------------------------------

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
DISABLE_MAGIC_FUNCTIONS="true"

plugins=(sudo fzf)

if [[ -f "$ZSH/oh-my-zsh.sh" ]]; then
    source "$ZSH/oh-my-zsh.sh"
fi

# --------------------------------------------------
# Zsh extensions
# --------------------------------------------------

if [[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

if [[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
    source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
fi

# --------------------------------------------------
# Powerlevel10k configuration
# --------------------------------------------------

[[ ! -f "$HOME/.p10k.zsh" ]] || source "$HOME/.p10k.zsh"

# --------------------------------------------------
# Keybindings
# --------------------------------------------------

bindkey -e
bindkey '^U' backward-kill-line
bindkey '^[[3~' delete-char
bindkey '^[[1;3C' forward-word
bindkey '^[[1;3D' backward-word
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line

# --------------------------------------------------
# Completion
# --------------------------------------------------

autoload -Uz compinit
compinit -d "$HOME/.cache/zcompdump"

zstyle ':completion:*' auto-description 'specify: %d'
zstyle ':completion:*' completer _expand _complete _correct _approximate
zstyle ':completion:*' format 'Completing %d'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' menu select=2

if command -v dircolors >/dev/null 2>&1; then
    eval "$(dircolors -b)"
fi

zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' list-colors ''
zstyle ':completion:*' list-prompt '%SAt %p: Hit TAB for more, or the character to insert%s'
zstyle ':completion:*' matcher-list '' 'm:{a-z}={A-Z}' 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=* l:|=*'
zstyle ':completion:*' menu select=long
zstyle ':completion:*' select-prompt '%SScrolling active: current selection at %p%s'
zstyle ':completion:*' use-compctl false
zstyle ':completion:*' verbose true
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'

# --------------------------------------------------
# History
# --------------------------------------------------

HISTFILE="$HOME/.zsh_history"
HISTSIZE=1000
SAVEHIST=2000

# --------------------------------------------------
# Aliases
# --------------------------------------------------

if command -v lsd >/dev/null 2>&1; then
    alias ll='lsd -lh --group-dirs=first'
    alias la='lsd -a --group-dirs=first'
    alias l='lsd --group-dirs=first'
    alias lla='lsd -lha --group-dirs=first'
    alias ls='lsd --group-dirs=first'
fi

if command -v batcat >/dev/null 2>&1; then
    alias cat='batcat'
    alias catnl='batcat --paging=never'
elif command -v bat >/dev/null 2>&1; then
    alias cat='bat'
    alias catnl='bat --paging=never'
fi

alias catn='command cat'

# --------------------------------------------------
# Custom functions
# --------------------------------------------------

# Create a standard directory structure for a new target.
function mkt() {
    mkdir -p nmap content exploits scripts
}

# Extract open ports and IP address from Nmap output.
function extractPorts() {
    if [[ -z "$1" || ! -f "$1" ]]; then
        echo "Usage: extractPorts <nmap-output-file>"
        return 1
    fi

    local ports
    local ip_address

    ports="$(command grep -oP '\d{1,5}/open' "$1" |
        awk -F/ '{print $1}' |
        xargs |
        tr ' ' ',')"

    ip_address="$(command grep -oP '\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}' "$1" |
        sort -u |
        head -n 1)"

    echo
    echo "[*] Extracting information..."
    echo
    echo "    [*] IP Address: $ip_address"
    echo "    [*] Open ports: $ports"
    echo

    if command -v xclip >/dev/null 2>&1; then
        printf '%s' "$ports" | xclip -sel clip
        echo "[*] Ports copied to clipboard."
    else
        echo "[!] xclip is not installed; ports were not copied."
    fi
}

# FZF file browser with file previews.
function fzf-lovely() {
    if ! command -v fzf >/dev/null 2>&1; then
        echo "[!] fzf is not installed."
        return 1
    fi

    local preview_cmd

    if command -v batcat >/dev/null 2>&1; then
        preview_cmd='batcat --style=numbers --color=always {}'
    elif command -v bat >/dev/null 2>&1; then
        preview_cmd='bat --style=numbers --color=always {}'
    elif command -v highlight >/dev/null 2>&1; then
        preview_cmd='highlight -O ansi -l {}'
    else
        preview_cmd='command cat {}'
    fi

    if [[ "$1" == "h" ]]; then
        fzf -m --reverse \
            --preview-window down:20 \
            --preview "([[ \$(file --mime {} 2>/dev/null) =~ binary ]] && echo '{} is a binary file') || ($preview_cmd) 2>/dev/null | head -500"
    else
        fzf -m \
            --preview "([[ \$(file --mime {} 2>/dev/null) =~ binary ]] && echo '{} is a binary file') || ($preview_cmd) 2>/dev/null | head -500"
    fi
}

# Securely remove a file using scrub and shred.
function rmk() {
    if [[ -z "$1" || ! -e "$1" ]]; then
        echo "Usage: rmk <file>"
        return 1
    fi

    if ! command -v scrub >/dev/null 2>&1; then
        echo "[!] scrub is not installed."
        return 1
    fi

    scrub -p dod "$1" || return 1
    shred -zun 10 -v "$1"
}
