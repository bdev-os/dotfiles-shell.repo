#!/usr/bin/env bash
# ==============================================================================
#  🔐 70-SSH-GENERAL — AGENTE SSH, CLAVES PERSONALES Y GIT HOSTING
# ==============================================================================

alias sshconf='nano ~/.ssh/config'
alias sshkeys='ls -la ~/.ssh/*.pub'
alias sshagent='eval "$(ssh-agent -s)"'
alias sshadd='ssh-add ~/.ssh/id_ed25519'
alias sshlist='ssh-add -l'
alias sshclear='ssh-add -D'
alias sshgh='ssh -T git@github.com'
alias sshgl='ssh -T git@gitlab.com'
alias sshcopy='xclip -sel clip < ~/.ssh/id_ed25519.pub'

sshpub() {
    cat "$HOME/.ssh/${1:-id_ed25519}.pub"
}

sshnew() {
    if [ -z "${1:-}" ]; then
        bdev-warn "Uso: sshnew <tu@email.com> [nombre_archivo]"
        return 1
    fi
    ssh-keygen -t ed25519 -C "$1" -f "$HOME/.ssh/${2:-id_ed25519_custom}"
    bdev-ok "Clave Ed25519 generada en ~/.ssh/${2:-id_ed25519_custom}"
}
