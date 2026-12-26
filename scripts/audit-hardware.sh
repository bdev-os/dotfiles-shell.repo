#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="${BDEV_BASE_DATA:-$HOME}/dotfiles"
MIRROR_MOUNT="${BDEV_MIRROR_NOTES:-$HOME/notes}"

if ! mountpoint -q "${BDEV_BASE_DATA:-/}"; then
    echo "❌ Error: El disco 'data' no está montado en ${BDEV_BASE_DATA:-$HOME}"
    exit 1
fi

DATE_STAMP=$(date "+%Y-%m-%d_%H-%M-%S")
OUTPUT_FILE="${1:-$BASE_DIR/docs/hardware-$(hostname)-${DATE_STAMP}.md}"
mkdir -p "$(dirname "$OUTPUT_FILE")"

sudo -v

HOSTNAME_SYS=$(hostname)
USER_SYS=$(whoami)
OS_NAME=$(grep -E '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d'"' -f2 || echo "Ubuntu Linux")
KERNEL_VER=$(uname -r)
UPTIME_STR=$(uptime -p 2>/dev/null || echo "N/A")
DATE_HUMAN=$(LC_TIME=es_ES.UTF-8 date "+%-d de %B de %Y, %H:%M:%S %Z" 2>/dev/null || date "+%Y-%m-%d %H:%M:%S %Z")

echo "🔍 Ejecutando auditoría profunda de CPU, GPU y RAM en $HOSTNAME_SYS..."

# ==============================================================================
# 1. RECOPILACIÓN DE DATOS DE CPU
# ==============================================================================
LSCPU_OUT=$(lscpu 2>/dev/null || true)
CPU_MODEL=$(echo "$LSCPU_OUT" | awk -F':' '/Model name:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_ARCH=$(echo "$LSCPU_OUT" | awk -F':' '/Architecture:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_VENDOR=$(echo "$LSCPU_OUT" | awk -F':' '/Vendor ID:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_SOCKETS=$(echo "$LSCPU_OUT" | awk -F':' '/Socket\(s\):/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_CORES_PER_SOCKET=$(echo "$LSCPU_OUT" | awk -F':' '/Core\(s\) per socket:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_THREADS_PER_CORE=$(echo "$LSCPU_OUT" | awk -F':' '/Thread\(s\) per core:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_TOTAL_THREADS=$(nproc --all 2>/dev/null || echo "N/A")
CPU_PHYS_CORES=$(( ${CPU_SOCKETS:-1} * ${CPU_CORES_PER_SOCKET:-1} ))

CPU_MAX_MHZ=$(echo "$LSCPU_OUT" | awk -F':' '/CPU max MHz:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_MIN_MHZ=$(echo "$LSCPU_OUT" | awk -F':' '/CPU min MHz:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_CUR_MHZ=$(awk -F':' '/cpu MHz/ {sum+=$2; count++} END {if(count>0) printf "%.0f", sum/count; else print "N/A"}' /proc/cpuinfo 2>/dev/null)

CPU_L1D=$(echo "$LSCPU_OUT" | awk -F':' '/L1d cache:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_L1I=$(echo "$LSCPU_OUT" | awk -F':' '/L1i cache:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_L2=$(echo "$LSCPU_OUT" | awk -F':' '/L2 cache:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_L3=$(echo "$LSCPU_OUT" | awk -F':' '/L3 cache:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
CPU_VIRT=$(echo "$LSCPU_OUT" | awk -F':' '/Virtualization:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')

CPU_GOV="N/A"
if [[ -f /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor ]]; then
    CPU_GOV=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor)
fi

CPU_DRIVER="N/A"
if [[ -f /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver ]]; then
    CPU_DRIVER=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver)
fi

# Instrucciones vectoriales (AVX2, AVX-512, FMA)
CPU_FLAGS=$(grep -m1 '^flags' /proc/cpuinfo 2>/dev/null || true)
AVX_SUPPORT="Básico (SSE)"
if echo "$CPU_FLAGS" | grep -qw "avx512f"; then
    AVX_SUPPORT="AVX-512 + FMA (Cómputo vectorial avanzado)"
elif echo "$CPU_FLAGS" | grep -qw "avx2"; then
    AVX_SUPPORT="AVX2 + FMA (Aceleración vectorial de 256 bits)"
elif echo "$CPU_FLAGS" | grep -qw "avx"; then
    AVX_SUPPORT="AVX (Primera generación)"
fi

# Temperaturas CPU vía sensors o thermal_zone
CPU_TEMP="N/A"
if command -v sensors >/dev/null 2>&1; then
    CPU_TEMP=$(sensors 2>/dev/null | awk '/Package id 0:|Tctl:|Core 0:/ {for(i=1;i<=NF;i++) if($i ~ /^\+?[0-9]+(\.[0-9]+)?°C$/) {print $i; exit}}' | tr -d '+')
fi
if [[ -z "$CPU_TEMP" || "$CPU_TEMP" == "N/A" ]]; then
    if [[ -f /sys/class/thermal/thermal_zone0/temp ]]; then
        RAW_T=$(cat /sys/class/thermal/thermal_zone0/temp)
        CPU_TEMP=$(awk "BEGIN {printf \"%.1f °C\", $RAW_T/1000}")
    fi
fi

# ==============================================================================
# 2. RECOPILACIÓN DE DATOS DE MEMORIA RAM Y SWAP
# ==============================================================================
RAM_TOTAL=$(free -h | awk '/^Mem:/ {print $2}')
RAM_USED=$(free -h | awk '/^Mem:/ {print $3}')
RAM_AVAIL=$(free -h | awk '/^Mem:/ {print $7}')
RAM_PCT=$(free | awk '/^Mem:/ {printf "%.0f%%", ($3/$2)*100}')

SWAP_TOTAL=$(free -h | awk '/^Swap:/ {print $2}')
SWAP_USED=$(free -h | awk '/^Swap:/ {print $3}')
SWAP_PCT=$(free | awk '/^Swap:/ {if($2>0) printf "%.0f%%", ($3/$2)*100; else print "0%"}')

DMI_MEM=$(sudo dmidecode -t memory 2>/dev/null || true)
MEM_MAX_CAP=$(echo "$DMI_MEM" | awk -F':' '/Maximum Capacity:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
MEM_SLOTS_TOTAL=$(echo "$DMI_MEM" | awk -F':' '/Number Of Devices:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')

MEM_MODULES_TABLE=""
SLOT_IDX=1
SLOTS_USED=0
MEM_TYPE_SUMMARY="N/A"
MEM_SPEED_SUMMARY="N/A"

if [[ -n "$DMI_MEM" ]]; then
    while IFS= read -r BLOCK; do
        [[ -z "$BLOCK" ]] && continue
        M_SIZE=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Size:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        [[ -z "$M_SIZE" || "$M_SIZE" == "No Module Installed" || "$M_SIZE" == "Unknown" ]] && continue
        
        SLOTS_USED=$((SLOTS_USED + 1))
        M_LOC=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Locator:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        M_TYPE=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Type:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        M_FORM=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Form Factor:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        M_SPEED=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Configured Memory Speed:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        [[ -z "$M_SPEED" || "$M_SPEED" == "Unknown" ]] && M_SPEED=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Speed:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        M_MANUF=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Manufacturer:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        M_PART=$(echo "$BLOCK" | awk -F':' '/^[ \t]*Part Number:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')

        MEM_TYPE_SUMMARY="${M_TYPE:-N/A}"
        MEM_SPEED_SUMMARY="${M_SPEED:-N/A}"
        MEM_MODULES_TABLE="${MEM_MODULES_TABLE}| \`${M_LOC:-Slot $SLOT_IDX}\` | \`${M_SIZE}\` | \`${M_TYPE:-N/A}\` (${M_FORM:-N/A}) | \`${M_SPEED:-N/A}\` | ${M_MANUF:-N/A} (\`${M_PART:-N/A}\`) |\n"
        SLOT_IDX=$((SLOT_IDX + 1))
    done < <(echo "$DMI_MEM" | awk 'BEGIN{RS="Memory Device"} NR>1 {print $0 "\n---END---"}' | awk 'BEGIN{RS="---END---"} {print}')
fi

SWAP_TABLE=""
while IFS= read -r S_LINE; do
    [[ -z "$S_LINE" ]] && continue
    S_NAME=$(echo "$S_LINE" | awk '{print $1}')
    S_TYPE=$(echo "$S_LINE" | awk '{print $2}')
    S_SIZE=$(echo "$S_LINE" | awk '{print $3}')
    S_USED=$(echo "$S_LINE" | awk '{print $4}')
    S_PRIO=$(echo "$S_LINE" | awk '{print $5}')
    SWAP_TABLE="${SWAP_TABLE}| \`${S_NAME}\` | \`${S_TYPE}\` | \`${S_SIZE}\` | \`${S_USED}\` | \`${S_PRIO}\` |\n"
done < <(swapon --show --noheadings 2>/dev/null || true)

# ==============================================================================
# 3. RECOPILACIÓN DE DATOS DE GPU (FILTRANDO ESTRICTAMENTE CONTROLADORES DE VÍDEO)
# ==============================================================================
# Filtrar por clase PCI de pantalla ([0300], [0301], [0302], [0380]) para evitar falsos positivos como USB 3.1
GPU_PCI_LIST=$(lspci -nn | grep -E '\[03(00|01|02|80)\]' || true)
GPU_PRIMARY_NAME=$(echo "$GPU_PCI_LIST" | head -n1 | sed -E 's/^[0-9a-fA-F:.]+ [^:]+: //; s/ \[[0-9a-fA-F]{4}:[0-9a-fA-F]{4}\].*//')
[[ -z "$GPU_PRIMARY_NAME" ]] && GPU_PRIMARY_NAME="No detectada"

GPU_DETAILS_MD=""
GPU_IDX=1
PRIMARY_K_DRIVER="N/A"

while IFS= read -r PCI_LINE; do
    [[ -z "$PCI_LINE" ]] && continue
    PCI_ID=$(echo "$PCI_LINE" | awk '{print $1}')
    PCI_DESC=$(echo "$PCI_LINE" | sed -E 's/^[0-9a-fA-F:.]+ //')
    PCI_VERBOSE=$(lspci -v -s "$PCI_ID" 2>/dev/null || true)
    K_DRIVER=$(echo "$PCI_VERBOSE" | awk -F':' '/Kernel driver in use:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
    K_MODULES=$(echo "$PCI_VERBOSE" | awk -F':' '/Kernel modules:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
    [[ "$GPU_IDX" -eq 1 && -n "$K_DRIVER" ]] && PRIMARY_K_DRIVER="$K_DRIVER"

    # Detectar VRAM dedicada y memoria GTT desde sysfs DRM si está disponible
    DRM_CARD=$(basename "$(readlink -f /sys/bus/pci/devices/0000:${PCI_ID}/drm/card* 2>/dev/null | head -n1)" 2>/dev/null || true)
    VRAM_INFO=""
    GPU_TEMP=""
    if [[ -n "$DRM_CARD" && -f "/sys/class/drm/${DRM_CARD}/device/mem_info_vram_total" ]]; then
        VRAM_TOTAL_B=$(cat "/sys/class/drm/${DRM_CARD}/device/mem_info_vram_total" 2>/dev/null || echo "0")
        VRAM_USED_B=$(cat "/sys/class/drm/${DRM_CARD}/device/mem_info_vram_used" 2>/dev/null || echo "0")
        VRAM_TOTAL_MB=$(awk "BEGIN {printf \"%.0f MB (%.2f GB)\", $VRAM_TOTAL_B/1048576, $VRAM_TOTAL_B/1073741824}")
        VRAM_USED_MB=$(awk "BEGIN {printf \"%.0f MB\", $VRAM_USED_B/1048576}")
        VRAM_INFO="\`${VRAM_TOTAL_MB}\` (En uso: \`${VRAM_USED_MB}\`)"
    else
        VRAM_BAR=$(echo "$PCI_VERBOSE" | grep -i "Memory at.*prefetchable" | head -n1 | sed -E 's/^[ \t]+//')
        VRAM_INFO="\`${VRAM_BAR:-Compartida dinámicamente con RAM del sistema}\`"
    fi

    # Temperatura de la GPU específica vía hwmon en sysfs
    HWMON_DIR=$(ls -d /sys/bus/pci/devices/0000:${PCI_ID}/hwmon/hwmon* 2>/dev/null | head -n1 || true)
    if [[ -n "$HWMON_DIR" && -f "${HWMON_DIR}/temp1_input" ]]; then
        G_RAW_T=$(cat "${HWMON_DIR}/temp1_input" 2>/dev/null || echo "0")
        if [[ "$G_RAW_T" -gt 0 ]]; then
            GPU_TEMP=$(awk "BEGIN {printf \"%.1f °C\", $G_RAW_T/1000}")
        fi
    fi

    GPU_TYPE_LABEL="Controlador Gráfico"
    if echo "$PCI_DESC" | grep -qiE "Ellesmere|RX 470|RX 480|RX 570|RX 580|RX 590|Navi|Radeon Pro|GeForce|RTX|GTX"; then
        GPU_TYPE_LABEL="GPU Dedicada — dGPU"
    elif echo "$PCI_DESC" | grep -qiE "Vega|Renoir|Cezanne|Barcelo|Raphael|Phoenix|UHD|Iris|HD Graphics"; then
        GPU_TYPE_LABEL="Gráfica Integrada — iGPU"
    fi

    GPU_DETAILS_MD="${GPU_DETAILS_MD}### 4.${GPU_IDX}. 🎮 \`${PCI_ID}\` — ${PCI_DESC} *(${GPU_TYPE_LABEL})*

* **Controlador del kernel activo:** \`${K_DRIVER:-N/A}\`
  * **Módulos disponibles (\`${K_MODULES:-N/A}\`):** Controladores de Linux cargados para gestionar la aceleración 2D/3D, salida de vídeo y cómputo de esta tarjeta gráfica.
* **Memoria de vídeo (VRAM / BAR):** ${VRAM_INFO}
  * **Asignación:** En tarjetas dedicadas (dGPU) indica su memoria física exclusiva de alta velocidad; en integradas (iGPU) refleja el bloque reservado dinámicamente desde la RAM principal."

    if [[ -n "$GPU_TEMP" ]]; then
        GPU_DETAILS_MD="${GPU_DETAILS_MD}
* **Temperatura del sensor gráfico:** \`${GPU_TEMP}\`
  * **Monitorización:** Lectura térmica directa del chip gráfico (\`${DRM_CARD:-PCI}\`)."
    fi

    GPU_DETAILS_MD="${GPU_DETAILS_MD}

---

"
    GPU_IDX=$((GPU_IDX + 1))
done <<< "$GPU_PCI_LIST"

# Comprobar APIs gráficas y de cómputo
ACCEL_MD=""
if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi >/dev/null 2>&1; then
    NV_INFO=$(nvidia-smi --query-gpu=name,driver_version,memory.total,memory.used,memory.free,temperature.gpu --format=csv,noheader 2>/dev/null | head -n1)
    ACCEL_MD="${ACCEL_MD}* 🟢 **NVIDIA CUDA:** \`${NV_INFO}\`
  * **Soporte:** Aceleración por hardware nativa disponible para tareas de cómputo paralelo y renderizado.\n"
fi

if command -v rocm-smi >/dev/null 2>&1 && rocm-smi >/dev/null 2>&1; then
    ACCEL_MD="${ACCEL_MD}* 🔴 **AMD ROCm:** \`Activo\`
  * **Soporte:** Entorno de cómputo paralelo AMD detectado y operativo en el sistema.\n"
fi

if command -v vulkaninfo >/dev/null 2>&1; then
    VK_DEVS=$(vulkaninfo --summary 2>/dev/null | awk -F'=' '/deviceName/ {gsub(/^[ \t]+/, "", $2); printf "%s | ", $2}' | sed 's/ | $//' || true)
    VK_VER=$(vulkaninfo --summary 2>/dev/null | awk -F'=' '/apiVersion/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' || true)
    if [[ -n "$VK_DEVS" ]]; then
        ACCEL_MD="${ACCEL_MD}* 🌋 **API Vulkan:** \`${VK_DEVS}\` (API \`${VK_VER:-N/A}\`)
  * **Soporte:** Interfaz gráfica y de cómputo de bajo nivel disponible para aplicaciones modernas y videojuegos.\n"
    fi
fi

if command -v glxinfo >/dev/null 2>&1; then
    GL_RENDERER=$(glxinfo -B 2>/dev/null | awk -F':' '/OpenGL renderer string:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' || true)
    GL_VER=$(glxinfo -B 2>/dev/null | awk -F':' '/OpenGL core profile version string:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' || true)
    if [[ -n "$GL_RENDERER" ]]; then
        ACCEL_MD="${ACCEL_MD}* 🖼️ **OpenGL Renderer:** \`${GL_RENDERER}\` (\`${GL_VER:-N/A}\`)
  * **Soporte:** Motor activo encargado de la aceleración gráfica del entorno de escritorio y ventanas.\n"
    fi
fi

[[ -z "$ACCEL_MD" ]] && ACCEL_MD="* ℹ️ **APIs Gráficas:** Instala \`mesa-utils\` o \`vulkan-tools\` para detallar versiones de OpenGL y Vulkan.\n"

# ==============================================================================
# 4. GENERACIÓN DEL DOCUMENTO MARKDOWN
# ==============================================================================
cat <<MD > "$OUTPUT_FILE"
# 🖥️ Auditoría Técnica de Hardware (CPU, RAM y GPU) — \`$HOSTNAME_SYS\`

> 📅 **Fecha de auditoría:** $DATE_HUMAN  
> 🖥️ **Host / Usuario:** \`$USER_SYS@$HOSTNAME_SYS\`  
> 🐧 **Sistema / Kernel:** $OS_NAME (\`$KERNEL_VER\`)  
> ⏱️ **Tiempo encendido (\`uptime\`):** $UPTIME_STR  
> 🛠️ **Herramientas empleadas:** \`lscpu\`, \`dmidecode\`, \`free\`, \`swapon\`, \`lspci\`, \`sensors\`

---

## 📊 1. Resumen Ejecutivo de Componentes

| Componente | Modelo / Capacidad | Especificación Clave | Estado / Carga Actual |
| :--- | :--- | :--- | :--- |
| 🧠 **Procesador (CPU)** | $CPU_MODEL | \`${CPU_PHYS_CORES} núcleos\` / \`${CPU_TOTAL_THREADS} hilos\` (\`${CPU_ARCH}\`) | Temp: \`${CPU_TEMP}\` • Gov: \`${CPU_GOV}\` |
| 🧬 **Memoria RAM** | \`${RAM_TOTAL}\` (${MEM_TYPE_SUMMARY}) | Velocidad: \`${MEM_SPEED_SUMMARY}\` • Slots: \`${SLOTS_USED}/${MEM_SLOTS_TOTAL:-?}\` | \`${RAM_USED}\` / \`${RAM_AVAIL}\` (**${RAM_PCT}**) |
| 🔄 **Memoria Swap** | \`${SWAP_TOTAL}\` | Intercambio en disco / ZRAM | \`${SWAP_USED}\` (**${SWAP_PCT}**) |
| 🎮 **Gráficos (GPU)** | $GPU_PRIMARY_NAME | Driver: \`${PRIMARY_K_DRIVER}\` | Instrucciones: \`${AVX_SUPPORT%% (*}\` |

---

## 🧠 2. Procesador (CPU) — Arquitectura y Rendimiento

### 2.1. 🪪 Identificación y Topología

* **Modelo:** \`$CPU_MODEL\`
  * **Fabricante y Arquitectura (\`${CPU_VENDOR}\` / \`${CPU_ARCH}\`):** Diseño interno y conjunto de instrucciones base del procesador.
* **Núcleos e Hilos:** **\`${CPU_PHYS_CORES} núcleos físicos\`** / **\`${CPU_TOTAL_THREADS} hilos lógicos\`**
  * **Distribución (\`${CPU_SOCKETS:-1}\` socket × \`${CPU_CORES_PER_SOCKET:-N/A}\` núcleos × \`${CPU_THREADS_PER_CORE:-1}\` hilo/núcleo):** Capacidad de procesamiento paralelo simultáneo (SMT / Hyper-Threading).
* **Virtualización por hardware:** \`${CPU_VIRT:-N/A}\`
  * **Soporte:** Permite ejecutar máquinas virtuales KVM/QEMU y contenedores aislados con aceleración nativa.
* **Extensiones vectoriales:** \`$AVX_SUPPORT\`
  * **Uso:** Acelera operaciones matemáticas complejas, procesamiento multimedia, compilación y cargas científicas.

### 2.2. ⚡ Frecuencias, Caché y Gestión Térmica

* **Frecuencia actual promedio:** \`${CPU_CUR_MHZ} MHz\`
  * **Rango operativo (\`${CPU_MIN_MHZ:-N/A} MHz\` – \`${CPU_MAX_MHZ:-N/A} MHz\`):** Velocidad mínima en reposo y máxima alcanzada en modo Turbo.
* **Gobernador y Driver de escalado:** \`${CPU_GOV}\` (\`${CPU_DRIVER}\`)
  * **Comportamiento:** Política del kernel que regula dinámicamente el voltaje y frecuencia según la demanda de trabajo.
* **Jerarquía de Memoria Caché:**
  * **Caché L1 (\`${CPU_L1D:-N/A}\` datos / \`${CPU_L1I:-N/A}\` inst.):** Memoria ultrarrápida integrada directamente dentro de cada núcleo.
  * **Caché L2 (\`${CPU_L2:-N/A}\`):** Memoria intermedia de baja latencia dedicada por núcleo o grupo de núcleos.
  * **Caché L3 (\`${CPU_L3:-N/A}\`):** Caché compartida de alta capacidad entre todos los núcleos para minimizar accesos a la RAM.
* **Temperatura actual:** **\`${CPU_TEMP}\`**
  * **Monitorización:** Lectura térmica directa del sensor del encapsulado del procesador.

---

## 🧬 3. Memoria RAM y Espacio de Intercambio (Swap)

### 3.1. 📈 Estado de Ocupación Actual

* **Capacidad Total Instalada:** **\`${RAM_TOTAL}\`** *(Máximo soportado por placa base: \`${MEM_MAX_CAP:-N/A}\`)*
  * **Distribución actual:** \`${RAM_USED}\` en ejecución / \`${RAM_AVAIL}\` disponibles (**${RAM_PCT}** de ocupación).

### 3.2. 🧩 Módulos Físicos Instalados (\`dmidecode\`)

| Ranura (Slot) | Capacidad | Tipo / Formato | Velocidad Configurada | Fabricante y Número de Parte |
| :--- | :--- | :--- | :--- | :--- |
$(if [[ -n "$MEM_MODULES_TABLE" ]]; then printf "%b" "$MEM_MODULES_TABLE"; else echo "| — | — | — | — | *(No se pudieron leer detalles físicos DMI)* |"; fi)

### 3.3. 🔄 Configuración de Swap / ZRAM Activa

| Dispositivo / Ruta | Tipo | Tamaño | En Uso | Prioridad |
| :--- | :--- | :--- | :--- | :--- |
$(if [[ -n "$SWAP_TABLE" ]]; then printf "%b" "$SWAP_TABLE"; else echo "| — | — | \`0B\` | \`0B\` | *(Sin swap activo)* |"; fi)

---

## 🎮 4. Procesador Gráfico (GPU) y Aceleración por Hardware

$(printf "%b" "$GPU_DETAILS_MD")### 4.${GPU_IDX}. 🚀 APIs Gráficas y Cómputo Detectadas

$(printf "%b" "$ACCEL_MD")
MD

echo "✅ Informe histórico de hardware generado en: $OUTPUT_FILE"

if mountpoint -q "$MIRROR_MOUNT"; then
    MIRROR_DIR="$MIRROR_MOUNT/docs"
    mkdir -p "$MIRROR_DIR"
    MIRROR_FILE="$MIRROR_DIR/$(basename "$OUTPUT_FILE")"
    cp -f "$OUTPUT_FILE" "$MIRROR_FILE"
    echo "🔄 Copia espejo sincronizada en: $MIRROR_FILE"
else
    echo "ℹ️ Pendrive no montado en $MIRROR_MOUNT; se omitió la copia espejo."
fi
