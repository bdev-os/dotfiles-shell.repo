# ==============================================================================
# 🖥️ SISTEMA, LIMPIEZA DE RAM Y AUDITORÍA (95-system-audit.sh)
# ==============================================================================

_bdev_scripts_dir() {
    local base="${BDEV_BASE_DATA:-${_BDEV_DOTFILES_ROOT:-$HOME/dotfiles}}"
    if [ -d "${base}/dotfiles/scripts" ]; then
        echo "${base}/dotfiles/scripts"
    elif [ -d "${base}/scripts" ]; then
        echo "${base}/scripts"
    else
        echo ""
    fi
}

_bdev_run_audit() {
    local script_name="$1"
    shift
    local sdir
    sdir=$(_bdev_scripts_dir)
    if [ -z "$sdir" ] || [ ! -f "${sdir}/${script_name}" ]; then
        bdev-err "No se encontró '${script_name}'. Configura BDEV_BASE_DATA en .env."
        return 1
    fi
    bash "${sdir}/${script_name}" "$@"
}

audit-disks() { _bdev_run_audit "audit-disks.sh" "$@"; }
audit-hardware() { _bdev_run_audit "audit-hardware.sh" "$@"; }
audit-all() {
    bdev-banner "AUDITORÍA INTEGRAL DE HARDWARE Y ALMACENAMIENTO" "Host: $(hostname)"
    audit-disks "$@" && audit-hardware "$@"
}

_bdev_ram_clean() {
    bdev-banner "OPTIMIZADOR DE MEMORIA RAM Y CACHÉ DEL KERNEL" "Host: $(hostname)"
    local before_kb after_kb freed_kb
    before_kb=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)
    bdev-info "RAM disponible antes: $(awk -v kb="$before_kb" 'BEGIN {printf "%.2f GB (%d MB)", kb/1048576, kb/1024}')"
    bdev-step 1 2 "Volcando buffers pendientes a disco (sync)..."
    sync
    bdev-step 2 2 "Liberando cachés del kernel (/proc/sys/vm/drop_caches)..."
    echo 3 | sudo tee /proc/sys/vm/drop_caches > /dev/null
    after_kb=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)
    freed_kb=$((after_kb - before_kb))
    bdev-info "RAM disponible ahora: $(awk -v kb="$after_kb" 'BEGIN {printf "%.2f GB (%d MB)", kb/1048576, kb/1024}')"
    if [ "$freed_kb" -gt 0 ]; then
        bdev-ok "Memoria recuperada: +$((freed_kb / 1024)) MB"
    else
        bdev-info "La caché del kernel ya estaba limpia."
    fi
    echo ""
}
alias ram-clean=_bdev_ram_clean
alias clean-ram=_bdev_ram_clean
alias _clean-ram=_bdev_ram_clean

alias _kill-9='kill -9'
alias _sys-reboot='sudo systemctl reboot'
alias _sys-shutdown='sudo systemctl poweroff'
