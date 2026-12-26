#!/usr/bin/env bash
# ==============================================================================
#  🔐 01-ENV — CARGADOR SEGURO DE VARIABLES DE ENTORNO PRIVADAS (.env)
# ==============================================================================

_bdev_load_env() {
    local env_candidates=(
        "${BDEV_BASE_DATA:-$HOME}/dotfiles/.env"
        "$HOME/.dotfiles.env"
    )
    local env_file
    for env_file in "${env_candidates[@]}"; do
        if [ -f "$env_file" ]; then
            set -a
            # shellcheck disable=SC1090
            . "$env_file"
            set +a
            return 0
        fi
    done
}

_bdev_load_env

alias env-edit='code ${BDEV_BASE_DATA:-$HOME}/dotfiles/.env'
