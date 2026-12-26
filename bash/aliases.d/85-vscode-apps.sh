# ==============================================================================
# 💻 VS CODE Y APLICACIONES LOCALES (85-vscode-apps.sh)
# ==============================================================================

alias vc='code .'
alias vcr='code -r .'
alias vcd='code --diff'
alias vcm='code --merge'
alias vce='code --list-extensions'
alias aliases='code "${BDEV_BASE_DATA:-$HOME}/dotfiles/bash/aliases.d"'

unalias cursor olm outline-manager 2>/dev/null || true

cursor() {
    local app="${BDEV_CURSOR_APPIMAGE:-}"
    if [ -n "$app" ] && [ -x "$app" ]; then
        "$app" --no-sandbox "$@" > /dev/null 2>&1 &
    else
        bdev-err "Configura BDEV_CURSOR_APPIMAGE en tu archivo .env"
        return 1
    fi
}

olm() {
    local app="${BDEV_OUTLINE_APPIMAGE:-}"
    if [ -n "$app" ] && [ -x "$app" ]; then
        "$app" --no-sandbox "$@" > /dev/null 2>&1 &
    else
        bdev-err "Configura BDEV_OUTLINE_APPIMAGE en tu archivo .env"
        return 1
    fi
}
alias outline-manager='olm'
