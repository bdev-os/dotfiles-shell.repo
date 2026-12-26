# ==============================================================================
# 🎨 CORE, IDENTIDAD VISUAL BRACODEV Y AYUDA MAESTRA (00-core.sh)
# ==============================================================================

# Paleta de colores oficiales BRACODEV (Púrpura eléctrico + Cian neón + Blanco)
export _BDEV_PURPLE='\033[38;5;141m'
export _BDEV_CYAN='\033[38;5;51m'
export _BDEV_BLUE='\033[38;5;39m'
export _BDEV_GREEN='\033[38;5;48m'
export _BDEV_YELLOW='\033[38;5;221m'
export _BDEV_RED='\033[38;5;203m'
export _BDEV_MAGENTA='\033[38;5;213m'
export _BDEV_WHITE='\033[1;37m'
export _BDEV_DIM='\033[2;37m'
export _BDEV_BOLD='\033[1m'
export _BDEV_BG_CYAN='\033[48;5;37m'
export _BDEV_NC='\033[0m'

# Badge oficial de marca (Fondo cyan, letras blancas, icono >_)
export _BDEV_BADGE="${_BDEV_BG_CYAN}${_BDEV_BOLD}${_BDEV_WHITE} >_ BDEV ${_BDEV_NC}"

# Banner principal con badge centrado en borde superior y rectángulo exacto
bdev-banner() {
    local title="$1"
    local subtitle="${2:-}"
    local inner_w=72

    local bar_side
    bar_side=$(printf '═%.0s' $(seq 1 31))
    echo -e "\n${_BDEV_PURPLE}╔${bar_side}${_BDEV_NC}${_BDEV_BADGE}${_BDEV_PURPLE}${bar_side}═╗${_BDEV_NC}"

    local pad_t=$(( inner_w - 2 - ${#title} ))
    [ "$pad_t" -lt 0 ] && pad_t=0
    local spaces_t
    spaces_t=$(printf '%*s' "$pad_t" '')
    echo -e "${_BDEV_PURPLE}║${_BDEV_NC}  ${_BDEV_BOLD}${_BDEV_CYAN}${title}${_BDEV_NC}${spaces_t}${_BDEV_PURPLE}║${_BDEV_NC}"

    if [ -n "$subtitle" ]; then
        local pad_s=$(( inner_w - 2 - ${#subtitle} ))
        [ "$pad_s" -lt 0 ] && pad_s=0
        local spaces_s
        spaces_s=$(printf '%*s' "$pad_s" '')
        echo -e "${_BDEV_PURPLE}║${_BDEV_NC}  ${_BDEV_DIM}${subtitle}${_BDEV_NC}${spaces_s}${_BDEV_PURPLE}║${_BDEV_NC}"
    fi

    local bar_bottom
    bar_bottom=$(printf '═%.0s' $(seq 1 "$inner_w"))
    echo -e "${_BDEV_PURPLE}╚${bar_bottom}╝${_BDEV_NC}"
}

bdev-section() {
    echo -e "\n${_BDEV_PURPLE}▸ ${_BDEV_BOLD}${_BDEV_WHITE}$1${_BDEV_NC}"
    echo -e "${_BDEV_DIM}  ──────────────────────────────────────────────────────────────────${_BDEV_NC}"
}

bdev-item() {
    printf "  ${_BDEV_CYAN}%-18s${_BDEV_NC} ${_BDEV_DIM}│${_BDEV_NC} %s\n" "$1" "$2"
}

bdev-step() {
    echo -e "  ${_BDEV_PURPLE}[${1}/${2}]${_BDEV_NC} ${_BDEV_CYAN}${3}${_BDEV_NC}"
}

bdev-ok()   { echo -e "${_BDEV_GREEN}✔ [BDEV]${_BDEV_NC} $1"; }
bdev-info() { echo -e "${_BDEV_CYAN}➜ [BDEV]${_BDEV_NC} $1"; }
bdev-warn() { echo -e "${_BDEV_YELLOW}⚠ [BDEV]${_BDEV_NC} $1"; }
bdev-err()  { echo -e "${_BDEV_RED}✖ [BDEV]${_BDEV_NC} $1" >&2; }

_bdev_fresh_all() {
    local installer="${1:-${_BDEV_ALIASES_INSTALLER:-}}"
    if [ -z "$installer" ] || [ ! -f "$installer" ]; then
        bdev-err "No se encontró install-aliases.sh. Pasa la ruta: fresh /ruta/a/bash"
        return 1
    fi
    if [ -d "$installer" ]; then
        installer="${installer%/}/install-aliases.sh"
    fi
    bash "$installer" && source "$HOME/.bashrc"
    bdev-ok "Todos los módulos fueron recargados en la sesión actual."
}
alias fresh='_bdev_fresh_all'
alias fresha='_bdev_fresh_all'
alias reload='source "$HOME/.bashrc" && bdev-ok "Entorno Bash recargado."'

_bdev_help_dynamic() {
    local filter="${1:-all}"
    local title_sub="Inventario completo de alias y funciones activas"
    [ "$filter" != "all" ] && title_sub="Filtro aplicado: '$filter'"
    bdev-banner "BRACODEV SHELL — EXPLORADOR DINÁMICO DE COMANDOS" "$title_sub"

    local count=0
    local dir mod mod_name header
    for dir in "$HOME/.bash_aliases.d" "$HOME/.bash_aliases.private.d"; do
        [ -d "$dir" ] || continue
        for mod in "$dir"/*.sh; do
            [ -r "$mod" ] || continue
            mod_name=$(basename "$mod" .sh)
            header=$(grep -m1 -E '^# [🎨🌍🎨🧭🌿🐳☁️⚡💚🔥🔑🌐🏢💻🤖📦🖥️]' "$mod" | sed 's/^# *//' || true)
            [ -z "$header" ] && header="$mod_name"
            [[ "$dir" == *"private.d"* ]] && header="🔐 [PRIVADO] $header"

            local items=""
            while IFS= read -r line; do
                if [[ "$line" =~ ^alias[[:space:]]+([^=]+)=(.+)$ ]]; then
                    local a_name="${BASH_REMATCH[1]}"
                    local a_val="${BASH_REMATCH[2]}"
                    a_val="${a_val#\'}" ; a_val="${a_val%\'}"
                    a_val="${a_val#\"}" ; a_val="${a_val%\"}"
                    if [ "$filter" = "all" ] || [[ "${mod_name,,} ${a_name,,} ${a_val,,}" == *"${filter,,}"* ]]; then
                        items+=$(printf "  ${_BDEV_CYAN}%-18s${_BDEV_NC} ${_BDEV_DIM}│${_BDEV_NC} %s\n" "$a_name" "$a_val")$'\n'
                        count=$((count + 1))
                    fi
                elif [[ "$line" =~ ^([a-zA-Z0-9_-]+)\(\)[[:space:]]*\{ ]] && [[ "${BASH_REMATCH[1]}" != _* ]]; then
                    local f_name="${BASH_REMATCH[1]}"
                    if [ "$filter" = "all" ] || [[ "${mod_name,,} ${f_name,,}" == *"${filter,,}"* ]]; then
                        items+=$(printf "  ${_BDEV_CYAN}%-18s${_BDEV_NC} ${_BDEV_DIM}│${_BDEV_NC} ${_BDEV_MAGENTA}[función]${_BDEV_NC} %s\n" "$f_name" "$mod_name")$'\n'
                        count=$((count + 1))
                    fi
                fi
            done < "$mod"

            if [ -n "$items" ]; then
                bdev-section "$header"
                printf "%s" "$items"
            fi
        done
    done

    echo ""
    bdev-info "Total comandos encontrados: ${count} (Usa 'bh' para vista resumida)"
    echo ""
}

bdev-help() {
    if [ -n "${1:-}" ]; then
        _bdev_help_dynamic "$1"
        return 0
    fi

    bdev-banner "BRACODEV SHELL ENVIRONMENT — GUÍA MAESTRA DE COMANDOS" "Host: $(hostname) • Ver todo: bh all • Filtrar: bh <tema>"

    bdev-section "🧭 NAVEGACIÓN, COMPRESIÓN Y CLI MODERNA"
    bdev-item ".. / ... / ...." "Subir 1, 2 o 3 niveles de directorio"
    bdev-item "mkcd <dir>" "Crea carpeta y entra en ella inmediatamente"
    bdev-item "extract <arch>" "Extrae .tar.gz, .zip, .7z, .rar, .xz, etc."
    bdev-item "compress <o> <e>" "Comprime carpetas/archivos según extensión"
    bdev-item "ls / ll / lt" "Listado enriquecido con eza (iconos y árbol)"
    bdev-item "ports / myip" "Puertos locales en escucha e IP pública"

    bdev-section "🌿 GIT MULTI-CUENTA Y WORKTREES"
    bdev-item "git-profiles" "Lista todas las cuentas configuradas en .env"
    bdev-item "git-use <alias>" "Activa identidad y llave SSH en el repo actual"
    bdev-item "git-clone <al> <u>" "Clona repo usando la identidad SSH elegida"
    bdev-item "gs / gaa / gc" "Status corto, add --all y commit -m"
    bdev-item "gwa / gwl / gwr" "Añadir, listar y eliminar git worktrees"

    bdev-section "🐳 DOCKER, COMPOSE Y KUBERNETES"
    bdev-item "dcu / dcd / dcl" "Compose up -d, down y logs -f"
    bdev-item "wait-healthy <c>" "Espera estado healthy en contenedor"
    bdev-item "kgp / kgs / kgn" "Pods, servicios y nodos en Kubernetes"

    bdev-section "☁️  AWS CLI Y TERRAFORM"
    bdev-item "aws-whoami" "Identidad STS activa en AWS"
    bdev-item "aws-ec2-ls" "Lista instancias EC2 con IP pública/privada"
    bdev-item "tfp / tfa / tfi" "Terraform plan, apply e init"

    bdev-section "⚡ NODE, VUE, QUASAR, PHP Y LARAVEL"
    bdev-item "pi / pd / pb" "pnpm install, dev y build"
    bdev-item "qd / qb" "Quasar dev y build"
    bdev-item "lara-new -h" "Creador avanzado de proyectos Laravel Sail"
    bdev-item "sail / art" "Atajos de Laravel Sail y PHP Artisan"

    bdev-section "📦 INSTALADORES, OPENCODE Y AUDITORÍA"
    bdev-item "bdev-install" "Catálogo e instaladores rápidos (binstall)"
    bdev-item "bdev-check" "Verifica versiones instaladas (bcheck)"
    bdev-item "oc / oc-continue" "Iniciar o continuar sesión en OpenCode"
    bdev-item "ram-clean" "Libera cachés de RAM con reporte antes/después"
    bdev-item "audit-all" "Audita discos y hardware (audit-disks/hardware)"

    if declare -f _bdev_private_help >/dev/null 2>&1; then
        _bdev_private_help
    fi
    echo ""
}
alias bh='bdev-help'
alias ahelp='bdev-help'
