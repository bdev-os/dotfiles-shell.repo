#!/usr/bin/env bash
# ==============================================================================
#  🧭 10-NAV-CLI — NAVEGACIÓN, COMPRESIÓN, HERRAMIENTAS CLI Y RED
# ==============================================================================

alias ..='cd ..'
alias ...='cd ../..'
alias ll='ls -alFh'
alias la='ls -A'
alias c='clear'
alias h='history | grep'
alias psg='ps aux | grep -v grep | grep -i -e VSZ -e'
alias reload='source ~/.bashrc && bdev-ok "Entorno Bash recargado."'
alias reloadh='source ~/.bashrc && clear && bh'

mkcd() {
    mkdir -p "$1" && cd "$1" || return 1
}

# Extrae cualquier archivo comprimido
extract() {
    if [ -z "${1:-}" ] || [ ! -f "$1" ]; then
        bdev-err "Archivo inválido: '${1:-}'"
        return 1
    fi
    bdev-info "Extrayendo $1..."
    case "$1" in
        *.tar.bz2) tar xjf "$1" ;;
        *.tar.gz)  tar xzf "$1" ;;
        *.tar.xz)  tar xJf "$1" ;;
        *.bz2)     bunzip2 "$1" ;;
        *.rar)     unrar x "$1" ;;
        *.gz)      gunzip "$1" ;;
        *.tar)     tar xf "$1" ;;
        *.tbz2)    tar xjf "$1" ;;
        *.tgz)     tar xzf "$1" ;;
        *.txz)     tar xJf "$1" ;;
        *.zip)     unzip "$1" ;;
        *.Z)       uncompress "$1" ;;
        *.7z)      7z x "$1" ;;
        *)         bdev-err "Formato no soportado: $1"; return 1 ;;
    esac
    bdev-ok "Extracción completada."
}

# Comprime archivos o carpetas según la extensión de salida
compress() {
    if [ $# -lt 2 ]; then
        bdev-warn "Uso: compress <salida.(tar.gz|tgz|tar.bz2|tar.xz|zip|7z|rar)> <archivo_o_carpeta...>"
        return 1
    fi
    local out="$1"
    shift
    bdev-info "Comprimiendo en $out..."
    case "$out" in
        *.tar.gz|*.tgz)   tar -czvf "$out" "$@" ;;
        *.tar.bz2|*.tbz2) tar -cjvf "$out" "$@" ;;
        *.tar.xz|*.txz)   tar -cJvf "$out" "$@" ;;
        *.tar)            tar -cvf "$out" "$@" ;;
        *.zip)            zip -r "$out" "$@" ;;
        *.7z)             7z a "$out" "$@" ;;
        *.rar)            rar a "$out" "$@" ;;
        *)                bdev-err "Extensión no soportada para '$out'"; return 1 ;;
    esac
    bdev-ok "Archivo creado: $out"
}

# Actualización Ubuntu / Debian
alias update='sudo apt update && sudo apt upgrade -y'
alias cleanup='sudo apt autoremove -y && sudo apt autoclean'

# Herramientas modernas CLI
if command -v eza >/dev/null 2>&1; then
    alias l='eza --icons --git'
    alias ll='eza -lah --git --icons'
    alias la='eza -lahA --git --icons'
    alias lt='eza --tree --level=2 --git --icons'
fi

if command -v bat >/dev/null 2>&1; then
    alias cat='bat --plain --no-pager'
    alias batp='bat --plain --no-pager'
fi

if command -v rg >/dev/null 2>&1; then
    alias grep='rg'
fi

if command -v fd >/dev/null 2>&1; then
    alias find='fd'
fi

if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi

if command -v fzf >/dev/null 2>&1; then
    eval "$(fzf --bash)"
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'
    if command -v bat >/dev/null 2>&1; then
        export FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --preview 'bat --color=always --style=numbers --line-range=:500 {}'"
    fi
fi

# Red y puertos
alias myip='curl -s ifconfig.me && echo ""'
alias localip="hostname -I | awk '{print \$1}'"
alias ports='sudo ss -tulanp'
