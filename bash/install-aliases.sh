#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

SOURCE_LOADER="${1:-$SCRIPT_DIR/.bash_aliases}"
PUBLIC_MODULES_DIR="${2:-$SCRIPT_DIR/aliases.d}"
PRIVATE_MODULES_DIR="${3:-$SCRIPT_DIR/private.d}"

TARGET_LOADER="$HOME/.bash_aliases"
TARGET_PUBLIC_DIR="$HOME/.bash_aliases.d"
TARGET_PRIVATE_DIR="$HOME/.bash_aliases.private.d"
BASHRC_FILE="$HOME/.bashrc"

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
META_START="# >>> BDEV_DOTFILES_META >>>"
META_END="# <<< BDEV_DOTFILES_META <<<"
LOADER_START="# >>> BDEV_LOAD_BASH_ALIASES >>>"
LOADER_END="# <<< BDEV_LOAD_BASH_ALIASES <<<"

if [ ! -f "$SOURCE_LOADER" ]; then
    echo "❌ Error: No se encontró el cargador principal en: $SOURCE_LOADER" >&2
    exit 1
fi

if [ ! -d "$PUBLIC_MODULES_DIR" ]; then
    echo "❌ Error: No se encontró la carpeta de módulos públicos en: $PUBLIC_MODULES_DIR" >&2
    exit 1
fi

SOURCE_LOADER_ABS="$(realpath "$SOURCE_LOADER")"
PUBLIC_DIR_ABS="$(realpath "$PUBLIC_MODULES_DIR")"
INSTALLER_ABS="$(realpath "${BASH_SOURCE[0]}")"
DOTFILES_ROOT_ABS="$(realpath "$DOTFILES_ROOT")"

# 1. Respaldar configuración existente en $HOME
if [ -f "$TARGET_LOADER" ]; then
    cp "$TARGET_LOADER" "${TARGET_LOADER}.bak.${TIMESTAMP}"
    echo "✔  Respaldo creado: ${TARGET_LOADER}.bak.${TIMESTAMP}"
fi

if [ -d "$TARGET_PUBLIC_DIR" ]; then
    cp -r "$TARGET_PUBLIC_DIR" "${TARGET_PUBLIC_DIR}.bak.${TIMESTAMP}"
fi

# 2. Instalar cargador principal + bloque de metadatos para `fresh` y `01-env.sh`
{
    echo "$META_START"
    echo "# Auto-generado por install-aliases.sh — no editar manualmente"
    printf '_BDEV_DOTFILES_ROOT=%q\n' "$DOTFILES_ROOT_ABS"
    printf '_BDEV_ALIASES_SOURCE=%q\n' "$SOURCE_LOADER_ABS"
    printf '_BDEV_ALIASES_MODULES_DIR=%q\n' "$PUBLIC_DIR_ABS"
    if [ -d "$PRIVATE_MODULES_DIR" ]; then
        PRIVATE_DIR_ABS="$(realpath "$PRIVATE_MODULES_DIR")"
        printf '_BDEV_ALIASES_PRIVATE_DIR=%q\n' "$PRIVATE_DIR_ABS"
    fi
    printf '_BDEV_ALIASES_INSTALLER=%q\n' "$INSTALLER_ABS"
    echo "$META_END"
    echo ""
    cat "$SOURCE_LOADER_ABS"
} > "$TARGET_LOADER"

echo "✅  Cargador instalado en: $TARGET_LOADER"

# 3. Sincronizar módulos públicos (aliases.d -> ~/.bash_aliases.d)
mkdir -p "$TARGET_PUBLIC_DIR"
if command -v rsync >/dev/null 2>&1; then
    rsync -a --delete "$PUBLIC_DIR_ABS/" "$TARGET_PUBLIC_DIR/"
else
    rm -rf "${TARGET_PUBLIC_DIR:?}"/*
    cp -r "$PUBLIC_DIR_ABS"/. "$TARGET_PUBLIC_DIR/"
fi
PUB_COUNT=$(find "$TARGET_PUBLIC_DIR" -maxdepth 1 -name '*.sh' | wc -l | xargs)
echo "✅  Módulos públicos sincronizados (${PUB_COUNT} archivos) en: $TARGET_PUBLIC_DIR"

# 4. Sincronizar módulos privados si existen (private.d -> ~/.bash_aliases.private.d)
if [ -d "$PRIVATE_MODULES_DIR" ]; then
    PRIVATE_DIR_ABS="$(realpath "$PRIVATE_MODULES_DIR")"
    mkdir -p "$TARGET_PRIVATE_DIR"
    if command -v rsync >/dev/null 2>&1; then
        rsync -a --delete "$PRIVATE_DIR_ABS/" "$TARGET_PRIVATE_DIR/"
    else
        rm -rf "${TARGET_PRIVATE_DIR:?}"/*
        cp -r "$PRIVATE_DIR_ABS"/. "$TARGET_PRIVATE_DIR/"
    fi
    PRIV_COUNT=$(find "$TARGET_PRIVATE_DIR" -maxdepth 1 -name '*.sh' | wc -l | xargs)
    echo "🔐  Módulos privados sincronizados (${PRIV_COUNT} archivos) en: $TARGET_PRIVATE_DIR"
else
    # Si no hay carpeta private.d (ej. instalación limpia del repo público), limpiar destino si existía
    if [ -d "$TARGET_PRIVATE_DIR" ]; then
        rm -rf "${TARGET_PRIVATE_DIR:?}"/*
    fi
    echo "➜ Sin carpeta private.d (modo repo público limpio)."
fi

# 5. Asegurar carga en ~/.bashrc
touch "$BASHRC_FILE"
if grep -qF "$LOADER_START" "$BASHRC_FILE" 2>/dev/null || grep -qE '^\s*(\.|source)\s+(~|\$HOME|\$\{HOME\})/\.bash_aliases' "$BASHRC_FILE" 2>/dev/null; then
    echo "ℹ️   Tu $BASHRC_FILE ya carga $TARGET_LOADER."
else
    cp "$BASHRC_FILE" "${BASHRC_FILE}.bak.${TIMESTAMP}"
    {
        echo ""
        echo "$LOADER_START"
        echo 'if [ -f "$HOME/.bash_aliases" ]; then'
        echo '    . "$HOME/.bash_aliases"'
        echo 'fi'
        echo "$LOADER_END"
    } >> "$BASHRC_FILE"
    echo "✔ Bloque de carga añadido a: $BASHRC_FILE"
fi

echo ""
echo "🎉  Instalación modular completada. Ejecuta: source ~/.bashrc && bh"
