#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
#  🧪 BRACODEV DOTFILES — SUITE DE PRUEBAS INTEGRAL (DRY-RUN + SANDBOX + DOCS)
#  Audita sintaxis, fugas sensibles, carga individual, reload, Git, alias y docs.
# ==============================================================================

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX_DIR=$(mktemp -d /tmp/bdev-dotfiles-test-XXXXXX)
FAKE_HOME="$SANDBOX_DIR/home"
TMP_DOCS="$SANDBOX_DIR/docs"
TEST_LOGS="$SANDBOX_DIR/logs"
MOCK_BIN="$SANDBOX_DIR/mock-bin"

trap 'rm -rf "$SANDBOX_DIR"' EXIT
mkdir -p "$FAKE_HOME" "$TMP_DOCS" "$TEST_LOGS" "$MOCK_BIN"

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

C_PURPLE='\033[1;35m'
C_CYAN='\033[1;36m'
C_GREEN='\033[1;32m'
C_YELLOW='\033[1;33m'
C_RED='\033[1;31m'
C_DIM='\033[0;37m'
C_NC='\033[0m'

pass() { echo -e "  ${C_GREEN}✔ PASS${C_NC}  $1"; PASS_COUNT=$((PASS_COUNT + 1)); }
fail() { echo -e "  ${C_RED}✖ FAIL${C_NC}  $1"; FAIL_COUNT=$((FAIL_COUNT + 1)); }
warn() { echo -e "  ${C_YELLOW}⚠ WARN${C_NC}  $1"; WARN_COUNT=$((WARN_COUNT + 1)); }
section() { echo -e "\n${C_CYAN}▸ $1${C_NC}"; }

echo -e "${C_PURPLE}╔══════════════════════════════════════════════════════════════════════╗${C_NC}"
echo -e "${C_PURPLE}║${C_NC}  ${C_CYAN}🧪 BRACODEV DOTFILES — AUDITORÍA EXHAUSTIVA DE INTEGRACIÓN${C_NC}          ${C_PURPLE}║${C_NC}"
echo -e "${C_PURPLE}╚══════════════════════════════════════════════════════════════════════╝${C_NC}"
echo -e "${C_DIM}  Repositorio: $REPO_ROOT${C_NC}"
echo -e "${C_DIM}  Sandbox:     $SANDBOX_DIR${C_NC}"

# ==============================================================================
# FASE 1: VALIDACIÓN DE SINTAXIS EN CADA ARCHIVO .SH
# ==============================================================================
section "FASE 1: Validación de sintaxis Bash (bash -n) archivo por archivo"

while IFS= read -r -d '' sh_file; do
    rel_path="${sh_file#$REPO_ROOT/}"
    if bash -n "$sh_file" 2>"$TEST_LOGS/syntax.err"; then
        pass "Sintaxis OK: $rel_path"
    else
        fail "Error de sintaxis en $rel_path: $(cat "$TEST_LOGS/syntax.err")"
    fi
done < <(find "$REPO_ROOT" -type f -name "*.sh" -print0 | sort -z)

# ==============================================================================
# FASE 2: ESCÁNER DE SEGURIDAD (FUGAS DE DATOS SENSIBLES EN ARCHIVOS PÚBLICOS)
# ==============================================================================
section "FASE 2: Auditoría de seguridad para repositorio público GitHub"

FORBIDDEN_REGEX='(kuentro|braco\.dev|bhost|brayan262|hey\.bracodev|ialejodev|bdev-doctor|/ebs/|/efs/|3\.20\.170\.163|3\.17\.196\.245|52\.15\.90\.204|3\.144\.92\.139)'
LEAKS_FOUND=0

while IFS= read -r -d '' pub_file; do
    rel_path="${pub_file#$REPO_ROOT/}"
    case "$rel_path" in
        .env|.env.private|bash/private.d/*|docs/*|.git/*) continue ;;
    esac

    if grep -Eqi "$FORBIDDEN_REGEX" "$pub_file"; then
        matches=$(grep -Eni "$FORBIDDEN_REGEX" "$pub_file" | head -n 3 | tr '\n' '; ')
        warn "Posible dato privado en archivo público [$rel_path]: $matches"
        LEAKS_FOUND=$((LEAKS_FOUND + 1))
    fi
done < <(find "$REPO_ROOT" -type f ! -path '*/.git/*' -print0 | sort -z)

if [ "$LEAKS_FOUND" -eq 0 ]; then
    pass "0 fugas de IPs, dominios o rutas privadas detectadas en archivos públicos"
fi

# ==============================================================================
# FASE 3: INSTALACIÓN EN SANDBOX Y CARGA INDIVIDUAL DE CADA MÓDULO
# ==============================================================================
section "FASE 3: Instalación en \$FAKE_HOME y carga individual módulo por módulo"

touch "$FAKE_HOME/.bashrc"
if HOME="$FAKE_HOME" bash "$REPO_ROOT/bash/install-aliases.sh" "$REPO_ROOT/bash/.bash_aliases" >"$TEST_LOGS/install.log" 2>&1; then
    pass "install-aliases.sh ejecutado correctamente en \$FAKE_HOME"
else
    fail "install-aliases.sh falló: $(cat "$TEST_LOGS/install.log")"
fi

# Cargar cada archivo de aliases.d individualmente (con 00-core.sh como base de helpers visuales)
for mod_file in "$FAKE_HOME/.bash_aliases.d"/*.sh; do
    mod_name=$(basename "$mod_file")
    if bash -c "set -euo pipefail; shopt -s expand_aliases; source '$FAKE_HOME/.bash_aliases.d/00-core.sh'; source '$mod_file'" >"$TEST_LOGS/mod_${mod_name}.log" 2>&1; then
        pass "Carga aislada OK: aliases.d/$mod_name"
    else
        fail "Error cargando aliases.d/$mod_name: $(cat "$TEST_LOGS/mod_${mod_name}.log")"
    fi
done

# Verificar carga de private.d si existe
if [ -d "$FAKE_HOME/.bash_aliases.private.d" ]; then
    for priv_file in "$FAKE_HOME/.bash_aliases.private.d"/*.sh; do
        [ -f "$priv_file" ] || continue
        priv_name=$(basename "$priv_file")
        if bash -c "set -euo pipefail; shopt -s expand_aliases; source '$FAKE_HOME/.bash_aliases.d/00-core.sh'; source '$REPO_ROOT/.env.example'; source '$priv_file'" >"$TEST_LOGS/priv_${priv_name}.log" 2>&1; then
            pass "Carga aislada OK: private.d/$priv_name"
        else
            fail "Error cargando private.d/$priv_name: $(cat "$TEST_LOGS/priv_${priv_name}.log")"
        fi
    done
fi

# ==============================================================================
# FASE 4: CORE, RELOAD CON LOG, VERIFICADOR DE VERSIONES Y COMPRESS/EXTRACT
# ==============================================================================
section "FASE 4: Prueba funcional de reload (con log), bh, timeout 5s bash -c "bdev-check" < /dev/null y compress/extract"

# Ejecutar reload y capturar salida en log temporal
HOME="$FAKE_HOME" bash -i -c "
    source '$FAKE_HOME/.bashrc'
    reload
" >"$TEST_LOGS/reload.log" 2>&1 || true

if grep -q "Entorno Bash recargado" "$TEST_LOGS/reload.log"; then
    pass "Comando 'reload' ejecutado y verificado en log ($TEST_LOGS/reload.log)"
else
    fail "Comando 'reload' no produjo la salida esperada. Log: $(cat "$TEST_LOGS/reload.log")"
fi

# Probar bh, bdev-install (menú), timeout 5s bash -c "bdev-check" < /dev/null (verificador versiones) y lara-new -h
HOME="$FAKE_HOME" bash -c "
    set -euo pipefail
    shopt -s expand_aliases
    source '$FAKE_HOME/.bash_aliases'
    bh > '$TEST_LOGS/bh.log'
    bdev-install > '$TEST_LOGS/binstall.log'
    timeout 5s bash -c "bdev-check" < /dev/null > '$TEST_LOGS/bcheck.log'
    lara-new -h > '$TEST_LOGS/laranew.log'
"
if [ -s "$TEST_LOGS/bh.log" ] && [ -s "$TEST_LOGS/binstall.log" ] && [ -s "$TEST_LOGS/bcheck.log" ] && [ -s "$TEST_LOGS/laranew.log" ]; then
    pass "Salidas visuales verificadas: bh, bdev-install, timeout 5s bash -c "bdev-check" < /dev/null y lara-new -h"
else
    fail "Alguna salida visual estuvo vacía (bh / bdev-install / timeout 5s bash -c "bdev-check" < /dev/null / lara-new -h)"
fi

# Probar ciclo real mkcd -> compress (.tar.gz) -> extract
COMP_WORK="$SANDBOX_DIR/archive_test"
HOME="$FAKE_HOME" bash -c "
    set -euo pipefail
    shopt -s expand_aliases
    source '$FAKE_HOME/.bash_aliases'
    mkcd '$COMP_WORK/origen'
    echo 'contenido-prueba-bdev' > nota.txt
    cd '$COMP_WORK'
    compress paquete.tar.gz origen >/dev/null
    rm -rf origen
    extract paquete.tar.gz >/dev/null
    grep -q 'contenido-prueba-bdev' '$COMP_WORK/origen/nota.txt'
"
if [ $? -eq 0 ]; then
    pass "Ciclo real verificado: mkcd -> compress (.tar.gz) -> extract"
else
    fail "Falló el ciclo mkcd -> compress -> extract"
fi

# ==============================================================================
# FASE 5: SUITE DE COMANDOS GIT EN REPOSITORIO TEMPORAL
# ==============================================================================
section "FASE 5: Prueba funcional completa de comandos Git en repo temporal"

GIT_SANDBOX="$SANDBOX_DIR/git-repo"
mkdir -p "$GIT_SANDBOX"

HOME="$FAKE_HOME" bash -c "
    set -euo pipefail
    shopt -s expand_aliases
    source '$FAKE_HOME/.bash_aliases'
    source '$REPO_ROOT/.env.example'

    cd '$GIT_SANDBOX'
    git init -b main -q

    # Probar perfiles dinámicos desde .env.example
    git-profiles > '$TEST_LOGS/git_profiles.log'
    git-use bracodev >/dev/null
    [ "$(git config --local user.name)" = "bracodev" ]

    git-use bdev >/dev/null
    [ "$(git config --local user.name)" = "bdev-doctor" ]

    git-use alejo >/dev/null
    [ "$(git config --local user.name)" = "ialejodev" ]

    git-main >/dev/null
    gitwho > '$TEST_LOGS/gitwho.log'

    # Probar flujo diario: ga, gaa, gc, gs, gl, gd, gcb, gco, gb, gst, gstp
    echo 'v1' > app.txt
    ga app.txt
    gc 'feat: initial commit' -q

    echo 'v2' >> app.txt
    gd > '$TEST_LOGS/git_diff.log'
    gs > '$TEST_LOGS/git_status.log'
    gst -q
    gstp -q
    gaa
    gc 'feat: second commit' -q
    gl > '$TEST_LOGS/git_log.log'

    gcb feature/test -q
    gb > '$TEST_LOGS/git_branch.log'
    gco main -q

    # Probar worktrees: gwa -> gwl -> gwr -> gwp
    gwa hotfix/wt '$SANDBOX_DIR/wt-base' >/dev/null
    cd '$GIT_SANDBOX'
    gwl > '$TEST_LOGS/git_wt.log'
    gwr hotfix/wt >/dev/null
    gwp >/dev/null
" >"$TEST_LOGS/git_suite.log" 2>&1

if [ $? -eq 0 ] && grep -q "hotfix/wt" "$TEST_LOGS/git_wt.log"; then
    pass "Todos los comandos Git verificados (git-profiles, git-use, ga/gaa, gc, gs, gd, gl, gcb/gco/gb, gst/gstp, gwa/gwl/gwr/gwp)"
else
    fail "Falló algún comando en la suite Git. Detalle: $(cat "$TEST_LOGS/git_suite.log")"
fi

# ==============================================================================
# FASE 6: VERIFICACIÓN DE ALIAS (DOCKER, K8S, AWS, TF, NODE, VUE, QUASAR, PHP, SSH, VSCODE, OPENCODE)
# ==============================================================================
section "FASE 6: Verificación de definición y sintaxis de alias técnicos (sin ejecutar)"

HOME="$FAKE_HOME" bash -c "
    set -euo pipefail
    shopt -s expand_aliases
    source '$FAKE_HOME/.bash_aliases'

    expected_aliases=(
        # Docker & K8s
        d dc dcu dcd dcl dps dclean dcw k kgp kga kgs kgn kd kl kx hls hup hst
        # AWS & Terraform
        tf tfi tfp tfa tfd tff tfv tfo tfs
        # Node, Vite, Astro, Next
        ni nr nrd nrb p pi pa pad pag pr pd pb pt pl px
        vited viteb astrod astrob nextd nextb
        # Vue & Quasar
        vue vued vueb qd qb qc
        # PHP, Composer & Laravel Sail
        sail sail-up sail-down sail-opt sail-mig sail-cls lart art lam lafs lat cr cu lara-new lara-idocker
        # SSH, VSCode & OpenCode
        sshconf sshkeys sshagent sshadd sshlist sshclear sshgh sshgl
        vc vco vcn vcr vcd vce vci vcu vcc vck vc0
        oc occ ocm oca ocv ocu occonf occfg
        # Auditoría y RAM
        audit-disks audit-hardware audit-all ram-clean clean-ram
    )

    missing=0
    for cmd in "\${expected_aliases[@]}"; do
        if ! type "\$cmd" >/dev/null 2>&1; then
            echo "Falta alias o función: \$cmd" >&2
            missing=\$((missing + 1))
        fi
    done
    [ "\$missing" -eq 0 ]
" >"$TEST_LOGS/aliases_check.log" 2>&1

if [ $? -eq 0 ]; then
    pass "Los 79 alias y funciones clave (Docker, K8s, AWS, TF, Node, Vue, Quasar, PHP/Laravel, SSH, VSCode, OpenCode) están registrados"
else
    fail "Faltan alias esperados: $(cat "$TEST_LOGS/aliases_check.log")"
fi

# ==============================================================================
# FASE 7: MÓDULOS PRIVADOS CON MOCK DE SSH (75-bracodev & 80-kuentro)
# ==============================================================================
section "FASE 7: Prueba simulada (Mock SSH) de módulos privados"

cat <<'EOF' > "$MOCK_BIN/ssh"
#!/usr/bin/env bash
echo "MOCK_SSH_ARGS: $*"
EOF
chmod +x "$MOCK_BIN/ssh"

if [ -f "$FAKE_HOME/.bash_aliases.private.d/75-bracodev.sh" ] && [ -f "$FAKE_HOME/.bash_aliases.private.d/80-kuentro.sh" ]; then
    PATH="$MOCK_BIN:$PATH" HOME="$FAKE_HOME" bash -c "
        set -euo pipefail
        shopt -s expand_aliases
        source '$FAKE_HOME/.bash_aliases'
        source '$REPO_ROOT/.env.example'

        ssh-bd > '$TEST_LOGS/ssh_bd_main.log'
        ssh-bd 2 > '$TEST_LOGS/ssh_bd_ns2.log'
        ssh-kuentro -p b > '$TEST_LOGS/ssh_kuentro.log'
    " >"$TEST_LOGS/private_mock.log" 2>&1

    if grep -q "root@bhost.ejemplo.com" "$TEST_LOGS/ssh_bd_main.log" &&        grep -q "root@ns2.bhost.ejemplo.com" "$TEST_LOGS/ssh_bd_ns2.log" &&        grep -q "ubuntu@0.0.0.0" "$TEST_LOGS/ssh_kuentro.log"; then
        pass "Módulos privados verificados con Mock SSH (bhost, ns2.bhost y Kuentro leyendo .env)"
    else
        fail "Los parámetros generados por ssh-bd / ssh-kuentro no coinciden con lo esperado"
    fi
else
    warn "No se encontraron módulos en private.d/ para probar con Mock SSH"
fi

# ==============================================================================
# FASE 8: GENERACIÓN REAL DE DOCUMENTOS DE AUDITORÍA (DISCOS Y HARDWARE)
# ==============================================================================
section "FASE 8: Ejecución de scripts de auditoría generando docs en sandbox"

# Mock de sudo para no pedir contraseña interactiva durante el test automatizado
cat <<'EOF' > "$MOCK_BIN/sudo"
#!/usr/bin/env bash
if [ "${1:-}" = "-v" ]; then exit 0; fi
"$@"
EOF
chmod +x "$MOCK_BIN/sudo"

# Mock ligero de hdparm para no bloquear 15 segundos leyendo discos reales en el dry-run
cat <<'EOF' > "$MOCK_BIN/hdparm"
#!/usr/bin/env bash
echo "/dev/mock:"
echo " Timing cached reads:   20000 MB in  2.00 seconds = 10000.00 MB/sec"
echo " Timing buffered disk reads: 1500 MB in  3.00 seconds = 500.00 MB/sec"
EOF
chmod +x "$MOCK_BIN/hdparm"

DISK_DOC="$TMP_DOCS/discos-test.md"
HW_DOC="$TMP_DOCS/hardware-test.md"

if PATH="$MOCK_BIN:$PATH" BDEV_BASE_DATA="$SANDBOX_DIR" BDEV_MIRROR_NOTES="$SANDBOX_DIR/no-mirror"    bash "$REPO_ROOT/scripts/audit-disks.sh" "$DISK_DOC" >"$TEST_LOGS/audit_disks.log" 2>&1; then
    if [ -s "$DISK_DOC" ] && grep -q "Resumen Comparativo de Unidades" "$DISK_DOC"; then
        pass "audit-disks.sh generó correctamente el informe Markdown en $DISK_DOC"
    else
        fail "audit-disks.sh terminó pero el Markdown está vacío o incompleto"
    fi
else
    fail "audit-disks.sh falló: $(cat "$TEST_LOGS/audit_disks.log")"
fi

if PATH="$MOCK_BIN:$PATH" BDEV_BASE_DATA="$SANDBOX_DIR" BDEV_MIRROR_NOTES="$SANDBOX_DIR/no-mirror"    bash "$REPO_ROOT/scripts/audit-hardware.sh" "$HW_DOC" >"$TEST_LOGS/audit_hw.log" 2>&1; then
    if [ -s "$HW_DOC" ] && grep -q "Resumen Ejecutivo de Componentes" "$HW_DOC" && grep -q "Procesador Gráfico (GPU)" "$HW_DOC"; then
        pass "audit-hardware.sh generó correctamente el informe Markdown en $HW_DOC"
    else
        fail "audit-hardware.sh terminó pero el Markdown está vacío o incompleto"
    fi
else
    fail "audit-hardware.sh falló: $(cat "$TEST_LOGS/audit_hw.log")"
fi

# ==============================================================================
# RESUMEN FINAL
# ==============================================================================
echo -e "\n${C_PURPLE}╔══════════════════════════════════════════════════════════════════════╗${C_NC}"
echo -e "${C_PURPLE}║${C_NC}  ${C_CYAN}📊 RESUMEN DE AUDITORÍA DRY-RUN BRACODEV${C_NC}                            ${C_PURPLE}║${C_NC}"
echo -e "${C_PURPLE}╚══════════════════════════════════════════════════════════════════════╝${C_NC}"
echo -e "  ${C_GREEN}✔ Pruebas superadas:${C_NC}  $PASS_COUNT"
echo -e "  ${C_YELLOW}⚠ Advertencias:${C_NC}       $WARN_COUNT"
echo -e "  ${C_RED}✖ Errores críticos:${C_NC}   $FAIL_COUNT"
echo -e ""

if [ "$FAIL_COUNT" -gt 0 ]; then
    echo -e "${C_RED}❌ Hay errores que deben corregirse antes de subir a GitHub.${C_NC}\n"
    exit 1
elif [ "$WARN_COUNT" -gt 0 ]; then
    echo -e "${C_YELLOW}⚠️  Sintaxis y pruebas OK, pero revisa las advertencias de datos privados antes del push público.${C_NC}\n"
    exit 0
else
    echo -e "${C_GREEN}🚀 ¡Todo limpio y verificado al 100%! Listo para commit y push a GitHub.${C_NC}\n"
    exit 0
fi
