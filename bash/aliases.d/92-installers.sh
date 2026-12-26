#!/usr/bin/env bash
# ==============================================================================
#  📦 92-INSTALLERS — CATÁLOGO DE INSTALADORES Y VERIFICADOR DE VERSIONES
# ==============================================================================

_bdev_check_row() {
    local name="$1"
    local installed="$2"
    local version="$3"
    local path_info="$4"
    if [ "$installed" = "yes" ]; then
        printf "  ${_BDEV_CYAN}%-16s${_BDEV_NC} ${_BDEV_GREEN}✔ Instalado   ${_BDEV_NC} %-22s ${_BDEV_DIM}%s${_BDEV_NC}
" "$name" "$version" "$path_info"
    else
        printf "  ${_BDEV_CYAN}%-16s${_BDEV_NC} ${_BDEV_RED}✖ No instalado${_BDEV_NC} %-22s ${_BDEV_DIM}%s${_BDEV_NC}
" "$name" "—" "install-${name}"
    fi
}

# Verifica qué herramientas del catálogo ya están instaladas y su versión exacta
bdev-check() {
    bdev-banner "ESTADO Y VERSIONES DE HERRAMIENTAS" "Auditoría del entorno local en $(hostname)"
    local ver path_bin

    # 1. OpenCode
    if command -v opencode >/dev/null 2>&1; then
        ver=$(opencode --version < /dev/null 2>/dev/null | head -n1 | xargs || echo "N/A")
        _bdev_check_row "opencode" "yes" "$ver" "$(command -v opencode)"
    else
        _bdev_check_row "opencode" "no" "" ""
    fi

    # 2. NVM
    export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
    if [ -s "$NVM_DIR/nvm.sh" ]; then
        # shellcheck disable=SC1091
        . "$NVM_DIR/nvm.sh" >/dev/null 2>&1 || true
    fi
    if command -v nvm >/dev/null 2>&1; then
        ver=$(nvm --version < /dev/null 2>/dev/null | head -n1 | xargs || echo "N/A")
        _bdev_check_row "nvm" "yes" "v${ver#v}" "$NVM_DIR"
    else
        _bdev_check_row "nvm" "no" "" ""
    fi

    # 3. Node.js
    if command -v node >/dev/null 2>&1; then
        ver=$(node -v 2>/dev/null | head -n1 | xargs || echo "N/A")
        _bdev_check_row "node" "yes" "$ver" "$(command -v node)"
    else
        _bdev_check_row "node" "no" "" ""
    fi

    # 4. pnpm
    if command -v pnpm >/dev/null 2>&1; then
        ver=$(pnpm -v 2>/dev/null | head -n1 | xargs || echo "N/A")
        _bdev_check_row "pnpm" "yes" "v${ver#v}" "$(command -v pnpm)"
    else
        _bdev_check_row "pnpm" "no" "" ""
    fi

    # 5. Bun
    if command -v bun >/dev/null 2>&1; then
        ver=$(bun -v 2>/dev/null | head -n1 | xargs || echo "N/A")
        _bdev_check_row "bun" "yes" "v${ver#v}" "$(command -v bun)"
    else
        _bdev_check_row "bun" "no" "" ""
    fi

    # 6. Yarn
    if command -v yarn >/dev/null 2>&1; then
        ver=$(yarn -v 2>/dev/null | head -n1 | xargs || echo "N/A")
        _bdev_check_row "yarn" "yes" "v${ver#v}" "$(command -v yarn)"
    else
        _bdev_check_row "yarn" "no" "" ""
    fi

    # 7. Ollama
    if command -v ollama >/dev/null 2>&1; then
        ver=$(ollama --version < /dev/null 2>/dev/null | head -n1 | awk '{print $NF}' || echo "N/A")
        _bdev_check_row "ollama" "yes" "$ver" "$(command -v ollama)"
    else
        _bdev_check_row "ollama" "no" "" ""
    fi

    # 8. Warp Terminal
    if command -v warp-terminal >/dev/null 2>&1; then
        ver=$(dpkg-query -W -f='${Version}' warp-terminal 2>/dev/null || echo "instalado")
        _bdev_check_row "warp" "yes" "$ver" "$(command -v warp-terminal)"
    else
        _bdev_check_row "warp" "no" "" ""
    fi

    # 9. Wave Terminal
    if command -v waveterm >/dev/null 2>&1; then
        ver=$(waveterm --version < /dev/null 2>/dev/null | head -n1 || dpkg-query -W -f='${Version}' waveterm 2>/dev/null || echo "instalado")
        _bdev_check_row "wave" "yes" "$ver" "$(command -v waveterm)"
    else
        _bdev_check_row "wave" "no" "" ""
    fi

    # 10. Yazi
    if command -v yazi >/dev/null 2>&1; then
        ver=$(yazi --version < /dev/null 2>/dev/null | head -n1 | awk '{print $2}' || echo "N/A")
        _bdev_check_row "yazi" "yes" "$ver" "$(command -v yazi)"
    else
        _bdev_check_row "yazi" "no" "" ""
    fi

    # 11. Astro (global o local)
    if command -v astro >/dev/null 2>&1; then
        ver=$(astro --version < /dev/null 2>/dev/null | head -n1 | xargs || echo "global")
        _bdev_check_row "astro" "yes" "$ver" "$(command -v astro)"
    elif [ -x "./node_modules/.bin/astro" ]; then
        ver=$(./node_modules/.bin/astro --version < /dev/null 2>/dev/null | head -n1 | xargs || echo "local")
        _bdev_check_row "astro" "yes" "$ver" "./node_modules/.bin/astro"
    else
        _bdev_check_row "astro" "no" "" ""
    fi

    # 12. Vue CLI (global)
    if command -v vue >/dev/null 2>&1; then
        ver=$(vue --version < /dev/null 2>/dev/null | head -n1 | xargs || echo "global")
        _bdev_check_row "vue" "yes" "$ver" "$(command -v vue)"
    else
        _bdev_check_row "vue" "no" "" ""
    fi

    # 13. Quasar CLI (global o local)
    if command -v quasar >/dev/null 2>&1; then
        ver=$(quasar --version < /dev/null 2>/dev/null | head -n1 | xargs || echo "global")
        _bdev_check_row "quasar" "yes" "$ver" "$(command -v quasar)"
    elif [ -x "./node_modules/.bin/quasar" ]; then
        ver=$(./node_modules/.bin/quasar --version < /dev/null 2>/dev/null | head -n1 | xargs || echo "local")
        _bdev_check_row "quasar" "yes" "$ver" "./node_modules/.bin/quasar"
    else
        _bdev_check_row "quasar" "no" "" ""
    fi

    echo -e ""
}
alias bcheck='bdev-check'

install-opencode() {
    bdev-banner "INSTALADOR: OPENCODE CLI" "Agente de ingeniería en terminal"
    curl -fsSL https://opencode.ai/install | bash
    bdev-ok "OpenCode instalado. Ejecuta 'oc' para iniciar."
}

install-nvm() {
    bdev-banner "INSTALADOR: NVM + NODE.JS LTS" "Gestor de versiones de Node"
    local latest_tag
    latest_tag=$(curl -fsSL https://api.github.com/repos/nvm-sh/nvm/releases/latest | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/' || echo "v0.40.1")
    bdev-info "Descargando NVM ${latest_tag}..."
    curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${latest_tag}/install.sh" | bash
    export NVM_DIR="$HOME/.nvm"
    # shellcheck disable=SC1091
    [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
    if command -v nvm >/dev/null 2>&1; then
        nvm install --lts
        nvm use --lts
    fi
    bdev-ok "NVM (${latest_tag}) y Node LTS instalados."
}

install-pnpm() {
    bdev-banner "INSTALADOR: PNPM" "Gestor de paquetes ultrarrápido"
    curl -fsSL https://get.pnpm.io/install.sh | sh -
    bdev-ok "pnpm instalado. Ejecuta 'reload' para actualizar tu PATH."
}

install-bun() {
    bdev-banner "INSTALADOR: BUN RUNTIME" "Runtime, bundler y gestor todo-en-uno"
    curl -fsSL https://bun.sh/install | bash
    bdev-ok "Bun instalado. Ejecuta 'reload' para actualizar tu PATH."
}

install-yarn() {
    bdev-banner "INSTALADOR: YARN" "Activación vía Corepack / npm"
    if command -v corepack >/dev/null 2>&1; then
        corepack enable
        corepack prepare yarn@stable --activate
    elif command -v npm >/dev/null 2>&1; then
        npm install -g yarn
    else
        bdev-err "Necesitas Node.js/npm instalado primero (ejecuta install-nvm)."
        return 1
    fi
    bdev-ok "Yarn habilitado correctamente."
}

install-ollama() {
    bdev-banner "INSTALADOR: OLLAMA" "Motor local de ejecución de LLMs"
    curl -fsSL https://ollama.com/install.sh | sh
    bdev-ok "Ollama instalado correctamente."
}

install-warp() {
    bdev-banner "INSTALADOR: WARP TERMINAL" "Paquete oficial .deb para Ubuntu/Debian"
    local tmp_deb
    tmp_deb=$(mktemp /tmp/warp-terminal-XXXXXX.deb)
    bdev-info "Descargando paquete .deb desde app.warp.dev..."
    curl -fL "https://app.warp.dev/download?package=deb" -o "$tmp_deb"
    sudo apt update && sudo apt install -y "$tmp_deb"
    rm -f "$tmp_deb"
    bdev-ok "Warp Terminal instalado. Ejecuta 'warp-terminal'."
}

install-wave() {
    bdev-banner "INSTALADOR: WAVE TERMINAL" "Terminal moderna open-source"
    if command -v snap >/dev/null 2>&1; then
        bdev-info "Instalando vía Snap (--classic)..."
        sudo snap install waveterm --classic
    else
        local deb_url tmp_deb
        deb_url=$(curl -fsSL https://api.github.com/repos/wavetermdev/waveterm/releases/latest | grep "browser_download_url.*amd64\.deb" | cut -d '"' -f 4 | head -n1)
        if [ -z "$deb_url" ]; then
            bdev-err "No se pudo obtener el enlace .deb de Wave Terminal."
            return 1
        fi
        tmp_deb=$(mktemp /tmp/waveterm-XXXXXX.deb)
        curl -fL "$deb_url" -o "$tmp_deb"
        sudo apt update && sudo apt install -y "$tmp_deb"
        rm -f "$tmp_deb"
    fi
    bdev-ok "Wave Terminal instalado. Ejecuta 'waveterm'."
}

install-yazi() {
    bdev-banner "INSTALADOR: YAZI FILE MANAGER" "Explorador de archivos TUI escrito en Rust"
    local tmp_dir
    tmp_dir=$(mktemp -d)
    bdev-info "Descargando binarios oficiales (yazi + ya)..."
    curl -fL "https://github.com/sxyazi/yazi/releases/latest/download/yazi-x86_64-unknown-linux-gnu.zip" -o "$tmp_dir/yazi.zip"
    unzip -q "$tmp_dir/yazi.zip" -d "$tmp_dir"
    sudo mv "$tmp_dir"/yazi-x86_64-unknown-linux-gnu/yazi /usr/local/bin/
    sudo mv "$tmp_dir"/yazi-x86_64-unknown-linux-gnu/ya /usr/local/bin/
    sudo chmod +x /usr/local/bin/yazi /usr/local/bin/ya
    rm -rf "$tmp_dir"
    bdev-ok "Yazi instalado en /usr/local/bin/yazi. Ejecuta 'yazi'."
}

install-astro() {
    bdev-banner "CREADOR DE PROYECTO: ASTRO" "Framework web orientado a contenido"
    if [ -n "${1:-}" ]; then
        npm create astro@latest "$1"
    else
        npm create astro@latest
    fi
}

install-vue() {
    bdev-banner "CREADOR DE PROYECTO: VUE 3" "Scaffolding oficial create-vue"
    if [ -n "${1:-}" ]; then
        npm create vue@latest "$1"
    else
        npm create vue@latest
    fi
}

install-quasar() {
    bdev-banner "INSTALADOR: QUASAR FRAMEWORK" "CLI global y creación de proyectos"
    if command -v pnpm >/dev/null 2>&1; then
        pnpm add -g @quasar/cli
    else
        npm install -g @quasar/cli
    fi
    bdev-ok "@quasar/cli instalado globalmente."
    if [ -n "${1:-}" ]; then
        npm init quasar "$1"
    fi
}

bdev-install() {
    local target="${1:-}"

    if [ -z "$target" ]; then
        bdev-banner "CATÁLOGO DE INSTALADORES BDEV" "Uso: bdev-install <herramienta> | bdev-check"
        bdev-item "status / check" "Verifica qué herramientas están instaladas y su versión"
        bdev-item "opencode" "Agente de código en terminal OpenCode"
        bdev-item "nvm" "Node Version Manager + Node.js LTS"
        bdev-item "pnpm" "Gestor de paquetes pnpm"
        bdev-item "bun" "Runtime y bundler ultrarrápido Bun"
        bdev-item "yarn" "Yarn vía Corepack / npm"
        bdev-item "ollama" "Servidor local de modelos LLM"
        bdev-item "warp" "Warp Terminal (.deb oficial)"
        bdev-item "wave" "Wave Terminal (Snap / .deb)"
        bdev-item "yazi" "Explorador de archivos TUI en Rust"
        bdev-item "astro [dir]" "Crea proyecto Astro"
        bdev-item "vue [dir]" "Crea proyecto Vue 3"
        bdev-item "quasar [dir]" "Instala @quasar/cli (y crea proyecto)"
        bdev-item "laravel" "Muestra guía completa de lara-new -h"
        echo -e ""
        return 0
    fi

    shift
    case "$target" in
        status|check) bdev-check "$@" ;;
        opencode)     install-opencode "$@" ;;
        nvm)          install-nvm "$@" ;;
        pnpm)         install-pnpm "$@" ;;
        bun)          install-bun "$@" ;;
        yarn)         install-yarn "$@" ;;
        ollama)       install-ollama "$@" ;;
        warp)         install-warp "$@" ;;
        wave)         install-wave "$@" ;;
        yazi)         install-yazi "$@" ;;
        astro)        install-astro "$@" ;;
        vue)          install-vue "$@" ;;
        quasar)       install-quasar "$@" ;;
        laravel)      lara-new -h ;;
        *)
            bdev-err "Instalador desconocido: '$target'. Ejecuta 'bdev-install' para ver la lista."
            return 1
            ;;
    esac
}
alias binstall='bdev-install'
