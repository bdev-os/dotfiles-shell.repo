#!/usr/bin/env bash

# ==============================================================================
#  🚀 BDEV BASH ALIASES & FUNCIONES
#  Archivo recomendado: ~/.bash_aliases
#  Ayuda interactiva:   aliases-help  |  ahelp
# ==============================================================================

if [ -d "$HOME/.bash_aliases.d" ]; then
    for _bdev_module in "$HOME/.bash_aliases.d"/*.sh; do
        if [ -r "$_bdev_module" ]; then
            . "$_bdev_module"
        fi
    done
    unset _bdev_module
fi