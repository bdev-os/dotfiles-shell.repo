#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="${BDEV_BASE_DATA:-$HOME}/dotfiles"
MIRROR_MOUNT="${BDEV_MIRROR_NOTES:-$HOME/notes}"

if ! mountpoint -q "${BDEV_BASE_DATA:-/}"; then
    echo "❌ Error: El disco 'data' no está montado en ${BDEV_BASE_DATA:-$HOME}"
    exit 1
fi

OUTPUT_FILE="${1:-$BASE_DIR/docs/discos-$(hostname).md}"
mkdir -p "$(dirname "$OUTPUT_FILE")"

sudo -v

HOSTNAME_SYS=$(hostname)
USER_SYS=$(whoami)
OS_NAME=$(grep -E '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d'"' -f2 || echo "Ubuntu Linux")
KERNEL_VER=$(uname -r)
DATE_HUMAN=$(LC_TIME=es_ES.UTF-8 date "+%-d de %B de %Y, %H:%M %Z" 2>/dev/null || date "+%Y-%m-%d %H:%M %Z")

TMP_SECTIONS=$(mktemp)
trap 'rm -f "$TMP_SECTIONS"' EXIT

echo "🔍 Ejecutando auditoría profunda de discos en $HOSTNAME_SYS..."

cat <<MD > "$OUTPUT_FILE"
# 💾 Inventario Técnico y Diagnóstico de Almacenamiento — \`$HOSTNAME_SYS\`

> 📅 **Fecha de auditoría:** $DATE_HUMAN
> 🖥️ **Host / Usuario:** \`$USER_SYS@$HOSTNAME_SYS\`
> 🐧 **Sistema / Kernel:** $OS_NAME (\`$KERNEL_VER\`)
> 🛠️ **Herramientas empleadas:** \`lsblk\`, \`udevadm\`, \`blockdev\`, \`df\`, \`findmnt\`, \`hdparm -Tt\`, \`smartctl -a\`

---

## 📊 1. Resumen Comparativo de Unidades

| Dispositivo | Modelo | Interfaz | Tipo | Capacidad | Particiones | Lectura Caché | Lectura Real | Estado SMART |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
MD

DISKS=$(lsblk -d -n -o NAME,TYPE | awk '$2=="disk" && $1 !~ /^(loop|ram|zram|sr)/ {print $1}' | sort -r)
IDX=1

for DISK in $DISKS; do
    DEV="/dev/$DISK"

    eval "$(lsblk -d -P -o MODEL,SERIAL,SIZE,ROTA,TRAN "$DEV")"
    MODEL=$(echo "${MODEL:-Desconocido}" | xargs)
    SERIAL=$(echo "${SERIAL:-N/A}" | xargs)
    SIZE=$(echo "${SIZE:-N/A}" | xargs)
    TRAN=$(echo "${TRAN:-N/A}" | xargs)
    ROTA="${ROTA:-1}"

    PTTYPE=$(sudo blkid -s PTTYPE -o value "$DEV" 2>/dev/null || echo "N/A")
    BYTES=$(sudo blockdev --getsize64 "$DEV" 2>/dev/null || echo "0")
    SECTORS=$(sudo blockdev --getsz "$DEV" 2>/dev/null || echo "0")
    LOG_SEC=$(sudo blockdev --getss "$DEV" 2>/dev/null || echo "512")
    PHY_SEC=$(sudo blockdev --getpbsz "$DEV" 2>/dev/null || echo "512")
    BYTES_FMT=$(printf "%'d" "$BYTES" 2>/dev/null || echo "$BYTES")
    SECTORS_FMT=$(printf "%'d" "$SECTORS" 2>/dev/null || echo "$SECTORS")

    UDEV_PROPS=$(udevadm info --query=property --name="$DEV" 2>/dev/null || true)
    VENDOR=$(echo "$UDEV_PROPS" | awk -F'=' '/ID_VENDOR=/ {print $2; exit}')
    WWN=$(echo "$UDEV_PROPS" | awk -F'=' '/ID_WWN=/ {print $2; exit}')
    BUS_PATH=$(echo "$UDEV_PROPS" | awk -F'=' '/ID_PATH=/ {print $2; exit}')

    if [[ "$DISK" == nvme* ]]; then
        ICON="⚡"
        TIPO_TABLA="SSD NVMe"
        INTERFAZ_TABLA="NVMe (PCIe)"
        ROL_TITULO="Unidad Principal NVMe"
    elif [[ "$TRAN" == "usb" ]]; then
        ICON="🔌"
        TIPO_TABLA="Flash / USB"
        INTERFAZ_TABLA="USB"
        ROL_TITULO="Unidad Extraíble USB"
    elif [[ "$ROTA" == "0" ]]; then
        ICON="🚀"
        TIPO_TABLA="SSD SATA"
        INTERFAZ_TABLA="SATA"
        ROL_TITULO="Unidad de Estado Sólido"
    else
        ICON="💿"
        TIPO_TABLA="HDD Mecánico"
        INTERFAZ_TABLA="SATA"
        ROL_TITULO="Disco Duro Mecánico"
    fi

    echo "  -> Analizando $DEV ($MODEL)..."

    SPEED_OUT=$(sudo hdparm -Tt "$DEV" 2>/dev/null || true)
    CACHED_MB=$(echo "$SPEED_OUT" | awk '/Timing cached reads/ {print $(NF-1), $NF}')
    BUFFERED_MB=$(echo "$SPEED_OUT" | awk '/Timing buffered disk reads/ {print $(NF-1), $NF}')
    CACHED_DETAIL=$(echo "$SPEED_OUT" | awk -F':' '/Timing cached reads/ {gsub(/^[ \t]+/, "", $2); gsub(/ =.*/, "", $2); print $2}')
    BUFFERED_DETAIL=$(echo "$SPEED_OUT" | awk -F':' '/Timing buffered disk reads/ {gsub(/^[ \t]+/, "", $2); gsub(/ =.*/, "", $2); print $2}')

    [[ -z "$CACHED_MB" ]] && CACHED_MB="N/A"
    [[ -z "$BUFFERED_MB" ]] && BUFFERED_MB="N/A"

    SMART_FULL=$(sudo smartctl -a "$DEV" 2>&1 || true)
    FIRMWARE=$(echo "$SMART_FULL" | awk -F':' '/Firmware Version:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
    [[ -z "$FIRMWARE" ]] && FIRMWARE=$(echo "$UDEV_PROPS" | awk -F'=' '/ID_REVISION=/ {print $2; exit}')
    [[ -z "$FIRMWARE" ]] && FIRMWARE="N/A"

    SATA_VER=$(echo "$SMART_FULL" | awk -F':' '/SATA Version is:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
    [[ -n "$SATA_VER" ]] && INTERFAZ_TABLA="$SATA_VER"

    NVME_VER=$(echo "$SMART_FULL" | awk -F':' '/NVMe Version:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
    [[ -n "$NVME_VER" ]] && INTERFAZ_TABLA="NVMe $NVME_VER (PCIe)"

    FORM_FACTOR=$(echo "$SMART_FULL" | awk -F':' '/Form Factor:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
    ROT_RATE=$(echo "$SMART_FULL" | awk -F':' '/Rotation Rate:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
    [[ "$ROT_RATE" == *"rpm"* ]] && TIPO_TABLA="HDD ($ROT_RATE)"

    TRIM_SUP=$(echo "$SMART_FULL" | awk -F':' '/TRIM Command:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')

    SMART_BLOQUE=""
    SMART_TABLA=""

    if echo "$SMART_FULL" | grep -q "Unknown USB bridge"; then
        USB_ID=$(echo "$SMART_FULL" | grep -oE '0x[0-9a-fA-F]+:0x[0-9a-fA-F]+' | head -n1)
        SMART_TABLA="⚠️ No soportado (\`${USB_ID:-USB}\`)"
        SMART_BLOQUE="#### 🩺 Salud y Telemetría SMART
* ⚠️ **Estado:** No disponible — el puente USB (\`${USB_ID:-genérico}\`) bloquea el paso de comandos SMART hacia la memoria flash."
    elif ! command -v smartctl >/dev/null 2>&1; then
        SMART_TABLA="❓ \`smartctl\` no instalado"
        SMART_BLOQUE="#### 🩺 Salud y Telemetría SMART
* ❓ **Estado:** Instala \`smartmontools\` (\`sudo apt install smartmontools\`) para habilitar diagnósticos."
    else
        HEALTH=$(echo "$SMART_FULL" | awk -F':' '/SMART overall-health|SMART Health Status/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
        [[ -z "$HEALTH" ]] && HEALTH="N/A"

        if [[ "$DISK" == nvme* ]]; then
            CRIT_WARN=$(echo "$SMART_FULL" | awk -F':' '/Critical Warning:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            PCT_USED=$(echo "$SMART_FULL" | awk -F':' '/Percentage Used:/ {gsub(/^[ \t]+|%/, "", $2); print $2; exit}')
            AVAIL_SPARE=$(echo "$SMART_FULL" | awk -F':' '/Available Spare:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            SPARE_THRESH=$(echo "$SMART_FULL" | awk -F':' '/Available Spare Threshold:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            LIFE_LEFT=$((100 - ${PCT_USED:-0}))
            TEMP_NVME=$(echo "$SMART_FULL" | awk -F':' '/^Temperature:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            TEMP_S1=$(echo "$SMART_FULL" | awk -F':' '/Temperature Sensor 1:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            TEMP_S2=$(echo "$SMART_FULL" | awk -F':' '/Temperature Sensor 2:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            WARN_TEMP=$(echo "$SMART_FULL" | awk -F':' '/Warning  Comp. Temp. Threshold:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            CRIT_TEMP=$(echo "$SMART_FULL" | awk -F':' '/Critical Comp. Temp. Threshold:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            POH=$(echo "$SMART_FULL" | awk -F':' '/Power On Hours:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            PCYCLES=$(echo "$SMART_FULL" | awk -F':' '/Power Cycles:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            UNSAFE=$(echo "$SMART_FULL" | awk -F':' '/Unsafe Shutdowns:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            DATA_READ=$(echo "$SMART_FULL" | awk -F':' '/Data Units Read:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            DATA_WRITTEN=$(echo "$SMART_FULL" | awk -F':' '/Data Units Written:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            HOST_READS=$(echo "$SMART_FULL" | awk -F':' '/Host Read Commands:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            HOST_WRITES=$(echo "$SMART_FULL" | awk -F':' '/Host Write Commands:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            ERR_INT=$(echo "$SMART_FULL" | awk -F':' '/Media and Data Integrity Errors:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')
            ERR_LOG=$(echo "$SMART_FULL" | awk -F':' '/Error Information Log Entries:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')

            SMART_TABLA="✅ **$HEALTH** (${LIFE_LEFT}% vida útil)"
            SMART_BLOQUE="#### 🩺 Salud y Telemetría SMART (\`smartctl -a\`)
* ✅ **Evaluación general:** \`$HEALTH\`
  * **Critical Warning (\`${CRIT_WARN:-0x00}\`):** Banderas de alerta crítica del controlador (\`0x00\` indica ausencia total de fallos activos).
* 🔋 **Desgaste y bloques de reserva:**
  * **Percentage Used (\`${PCT_USED:-0}%\`):** Porcentaje estimado de vida útil consumida de las celdas NAND (**${LIFE_LEFT}% restante**).
  * **Available Spare (\`${AVAIL_SPARE:-N/A}\`):** Bloques de repuesto sanos disponibles para reemplazar celdas desgastadas (umbral mínimo: \`${SPARE_THRESH:-N/A}\`).
* 🌡️ **Temperatura y umbrales:**
  * **Temperatura actual (\`${TEMP_NVME:-N/A}\`):** Temperatura compuesta del controlador y memoria flash (Sensor 1: \`${TEMP_S1:-N/A}\`, Sensor 2: \`${TEMP_S2:-N/A}\`).
  * **Límites térmicos (\`${WARN_TEMP:-N/A}\` / \`${CRIT_TEMP:-N/A}\`):** Umbrales de advertencia y apagado crítico por sobrecalentamiento.
* ⏱️ **Tiempo y ciclos de uso:**
  * **Power On Hours (\`${POH:-N/A} h\`):** Horas totales acumuladas con alimentación eléctrica.
  * **Power Cycles (\`${PCYCLES:-N/A}\`):** Cantidad total de encendidos completos de la unidad.
  * **Unsafe Shutdowns (\`${UNSAFE:-0}\`):** Cortes de energía abruptos o reinicios forzados sin vaciado previo de caché.
* 📈 **Tráfico acumulado e integridad:**
  * **Data Units Read / Written (\`${DATA_READ:-N/A}\` / \`${DATA_WRITTEN:-N/A}\`):** Volumen histórico de datos leídos y escritos (\`${HOST_READS:-N/A}\` / \`${HOST_WRITES:-N/A}\` comandos).
  * **Media & Data Integrity Errors (\`${ERR_INT:-0}\`):** Errores de lectura/escritura no recuperables (\`${ERR_LOG:-0}\` registros en el historial de fallos)."
        else
            TEMP_SATA=$(echo "$SMART_FULL" | awk '$1=="194" {print $10 " °C"; exit}')
            POH_SATA=$(echo "$SMART_FULL" | awk '$1=="9" {print $10; exit}')
            PCYCLES_SATA=$(echo "$SMART_FULL" | awk '$1=="12" {print $10; exit}')
            START_STOP=$(echo "$SMART_FULL" | awk '$1=="4" {print $10; exit}')
            LOAD_CYCLE=$(echo "$SMART_FULL" | awk '$1=="193" {print $10; exit}')
            REALLOC=$(echo "$SMART_FULL" | awk '$1=="5" {print $10; exit}')
            PENDING=$(echo "$SMART_FULL" | awk '$1=="197" {print $10; exit}')
            UNCORR_OFF=$(echo "$SMART_FULL" | awk '$1=="198" {print $10; exit}')
            UDMA_CRC=$(echo "$SMART_FULL" | awk '$1=="199" {print $10; exit}')
            REP_UNCORR=$(echo "$SMART_FULL" | awk '$1=="187" {print $10; exit}')
            CMD_TIMEOUT=$(echo "$SMART_FULL" | awk '$1=="188" {print $10; exit}')
            GSENSE=$(echo "$SMART_FULL" | awk '$1=="191" {print $10; exit}')
            SSD_LIFE=$(echo "$SMART_FULL" | awk '$1=="231" {print $10; exit}')
            LBAS_WRITTEN=$(echo "$SMART_FULL" | awk '$1=="241" {print $10; exit}')
            ATA_ERR_CNT=$(echo "$SMART_FULL" | awk -F':' '/ATA Error Count:/ {gsub(/^[ \t]+/, "", $2); print $2; exit}')

            if [[ -n "$SSD_LIFE" ]]; then
                SMART_TABLA="✅ **$HEALTH** (${SSD_LIFE}% vida útil)"
                SSD_EXTRA="
* 🔋 **Desgaste de celdas NAND:**
  * **Vida útil restante (ID 231) (\`${SSD_LIFE}%\`):** Porcentaje estimado de salud remanente de la memoria flash del SSD."
                if [[ -n "$LBAS_WRITTEN" ]]; then
                    SSD_EXTRA="${SSD_EXTRA}
  * **Total LBAs Written (ID 241) (\`${LBAS_WRITTEN}\`):** Contador acumulado de bloques lógicos escritos en toda la vida útil del disco."
                fi
            elif [[ "${REP_UNCORR:-0}" -gt 0 ]]; then
                SMART_TABLA="⚠️ **$HEALTH** (${REP_UNCORR} errores hist.)"
                SSD_EXTRA=""
            else
                SMART_TABLA="✅ **$HEALTH**"
                SSD_EXTRA=""
            fi

            ALERTS_BLOCK=""
            if [[ "${REP_UNCORR:-0}" -gt 0 ]]; then
                ALERTS_BLOCK="
* 🚨 **Alertas e historial de fallos:**
  * **Reported_Uncorrect (ID 187) (\`${REP_UNCORR}\`):** Cantidad de operaciones de lectura/escritura que fallaron y no pudieron recuperarse mediante corrección de errores ECC.
  * **ATA Error Count (\`${ATA_ERR_CNT:-$REP_UNCORR}\`):** Total histórico de errores de comandos registrados en el log interno del disco (solo conserva el detalle de los últimos 5 eventos).
  * **Command_Timeout (ID 188) (\`${CMD_TIMEOUT:-0}\`):** Operaciones abortadas porque el disco tardó demasiado en responder al controlador SATA.
  * **G-Sense Error Rate (ID 191) (\`${GSENSE:-0}\`):** Golpes físicos, caídas o vibraciones bruscas detectadas por el acelerómetro interno mientras el disco estaba operando."
            fi

            MECH_BLOCK=""
            if [[ -n "$START_STOP" || -n "$LOAD_CYCLE" ]]; then
                [[ -n "$START_STOP" ]] && MECH_BLOCK="${MECH_BLOCK}
  * **Start_Stop_Count (ID 4) (\`${START_STOP}\`):** Veces que el motor del disco giró desde reposo y se detuvo por ahorro de energía."
                [[ -n "$LOAD_CYCLE" ]] && MECH_BLOCK="${MECH_BLOCK}
  * **Load_Cycle_Count (ID 193) (\`${LOAD_CYCLE}\`):** Ciclos de aparcado y desaparcado de los cabezales magnéticos sobre la rampa de seguridad."
            fi

            SMART_BLOQUE="#### 🩺 Salud y Telemetría SMART (\`smartctl -a\`)
* ✅ **Evaluación general:** \`$HEALTH\` — El autodiagnóstico interno del fabricante no detecta fallo inminente.${SSD_EXTRA}
* 🧱 **Integridad de sectores y bus:**
  * **Reallocated_Sector_Ct (ID 5) (\`${REALLOC:-0}\`):** Sectores dañados que el disco ya aisló y movió al área de reserva (\`0\` es ideal).
  * **Current_Pending_Sector (ID 197) (\`${PENDING:-0}\`):** Sectores inestables esperando ser reasignados o verificados en la próxima escritura.
  * **Offline_Uncorrectable (ID 198) (\`${UNCORR_OFF:-0}\`):** Sectores defectuosos irreversibles detectados durante escaneos en segundo plano.
  * **UDMA_CRC_Error_Count (ID 199) (\`${UDMA_CRC:-0}\`):** Errores de comunicación en la transferencia de datos (suelen indicar fallo en el cable o conector SATA).${ALERTS_BLOCK}
* 🌡️ **Temperatura operativa:**
  * **Temperature_Celsius (ID 194) (\`${TEMP_SATA:-N/A}\`):** Temperatura interna actual del dispositivo.
* ⏱️ **Tiempo de uso y desgaste mecánico:**
  * **Power_On_Hours (ID 9) (\`${POH_SATA:-N/A} h\`):** Horas totales que la unidad ha permanecido encendida.
  * **Power_Cycle_Count (ID 12) (\`${PCYCLES_SATA:-N/A}\`):** Número total de ciclos completos de encendido y apagado.${MECH_BLOCK}"
        fi
    fi

    # Construir Tabla 1 (Info básica) y Tabla 2 (UUID y datos de fstab)
    PART_TABLE_BASIC=""
    PART_TABLE_FSTAB=""

    while IFS= read -r P_LINE; do
        [[ -z "$P_LINE" ]] && continue
        eval "$P_LINE"
        P_NAME="/dev/${NAME}"
        P_FS="${FSTYPE:-sin formato}"
        P_SIZE="${SIZE:-N/A}"
        P_LABEL="${LABEL:-*(sin etiqueta)*}"
        P_UUID="${UUID:-N/A}"
        P_MNT="${MOUNTPOINT:-}"

        if [[ -n "$P_MNT" ]]; then
            DF_INFO=$(df -h --output=used,avail,pcent "$P_MNT" 2>/dev/null | tail -n1 | xargs || true)
            P_USED=$(echo "$DF_INFO" | awk '{print $1}')
            P_AVAIL=$(echo "$DF_INFO" | awk '{print $2}')
            P_PCT=$(echo "$DF_INFO" | awk '{print $3}')
            USO_STR="${P_USED:-?} / ${P_AVAIL:-?} (**${P_PCT:-?}**)"
            MNT_STR="\`$P_MNT\`"
        else
            USO_STR="—"
            MNT_STR="*(no montada)*"
        fi

        # Consultar datos activos y de /etc/fstab con findmnt
        FSTAB_LINE=$(findmnt --fstab -n -o TARGET,FSTYPE,OPTIONS -S "UUID=$P_UUID" 2>/dev/null | head -n1 || true)
        if [[ -z "$FSTAB_LINE" && -n "$P_MNT" ]]; then
            FSTAB_LINE=$(findmnt --fstab -n -o TARGET,FSTYPE,OPTIONS -T "$P_MNT" 2>/dev/null | head -n1 || true)
        fi

        if [[ -n "$FSTAB_LINE" ]]; then
            FS_TARGET=$(echo "$FSTAB_LINE" | awk '{print $1}')
            FS_TYPE=$(echo "$FSTAB_LINE" | awk '{print $2}')
            FS_OPTS=$(echo "$FSTAB_LINE" | awk '{print $3}')
            FSTAB_STR="\`$FS_TARGET\` • \`$FS_TYPE\` • \`$FS_OPTS\`"
        else
            # Mostrar opciones activas si está montada fuera de fstab (ej. udisks2)
            ACTIVE_OPTS=$(findmnt -n -o OPTIONS "$P_NAME" 2>/dev/null | head -n1 || true)
            if [[ -n "$ACTIVE_OPTS" ]]; then
                FSTAB_STR="*(No en fstab — montaje dinámico)* \`$ACTIVE_OPTS\`"
            else
                FSTAB_STR="*(Sin entrada en /etc/fstab)*"
            fi
        fi

        PART_TABLE_BASIC="${PART_TABLE_BASIC}| \`${P_NAME}\` | \`${P_FS}\` | ${P_LABEL} | \`${P_SIZE}\` | ${USO_STR} | ${MNT_STR} |\n"
        PART_TABLE_FSTAB="${PART_TABLE_FSTAB}| \`${P_NAME}\` | \`${P_UUID}\` | ${FSTAB_STR} |\n"
    done < <(lsblk -P -n -o NAME,FSTYPE,SIZE,LABEL,UUID,MOUNTPOINT "$DEV" | tail -n +2)

    if [[ -n "$PART_TABLE_BASIC" ]]; then
        PART_SECTION="#### 🗂️ Particiones y Uso de Espacio

| Partición | Formato | Etiqueta | Tamaño | Uso / Disponible | Punto de Montaje |
| :--- | :--- | :--- | :--- | :--- | :--- |
$(printf "%b" "$PART_TABLE_BASIC")
#### 🔗 Identificadores y Configuración \`/etc/fstab\`

| Partición | UUID | Destino, Tipo y Opciones (\`fstab\` / Activo) |
| :--- | :--- | :--- |
$(printf "%b" "$PART_TABLE_FSTAB")"
    else
        PART_SECTION="#### 🗂️ Particiones y Uso de Espacio
* *Sin particiones detectadas en este dispositivo.*"
    fi

    # Fila en la tabla resumen global
    echo "| $ICON **\`$DEV\`** | $MODEL | $INTERFAZ_TABLA | $TIPO_TABLA | \`$SIZE\` | \`$PTTYPE\` | $CACHED_MB | **$BUFFERED_MB** | $SMART_TABLA |" >> "$OUTPUT_FILE"

    HW_EXTRA=""
    [[ -n "$FORM_FACTOR" ]] && HW_EXTRA="$HW_EXTRA • Factor forma: \`$FORM_FACTOR\`"
    [[ -n "$TRIM_SUP" ]] && HW_EXTRA="$HW_EXTRA • TRIM: \`$TRIM_SUP\`"
    [[ -n "$WWN" ]] && HW_EXTRA="$HW_EXTRA • WWN: \`$WWN\`"

    cat <<SEC >> "$TMP_SECTIONS"

### 2.${IDX}. $ICON \`$DEV\` — $MODEL *($ROL_TITULO)*

#### 🪪 Identificación y Geometría
* **Modelo / Fabricante:** \`$MODEL\` ${VENDOR:+(Vendor: \`$VENDOR\`)}
* **Número de serie / Firmware:** \`$SERIAL\` • Firmware: \`$FIRMWARE\`
* **Interfaz y Bus:** \`$INTERFAZ_TABLA\` • \`ROTA=$ROTA\`${HW_EXTRA}
* **Ruta física de bus:** \`${BUS_PATH:-N/A}\`
* **Capacidad y Sectores:** \`$BYTES_FMT bytes\` (**\`$SIZE\`**) • \`$SECTORS_FMT\` sectores • Lógico \`${LOG_SEC} B\` / Físico \`${PHY_SEC} B\`
* **Tabla de particiones:** \`$PTTYPE\`

$PART_SECTION
#### ⚡ Rendimiento de Lectura (\`hdparm -Tt\`)
* **Lectura en caché (RAM):** \`$CACHED_MB\` *($CACHED_DETAIL)*
* **Lectura sostenida en disco:** **\`$BUFFERED_MB\`** *($BUFFERED_DETAIL)*

$SMART_BLOQUE

---

SEC
    IDX=$((IDX + 1))
done

cat <<MD >> "$OUTPUT_FILE"

---

## 🔍 2. Ficha Técnica Detallada por Unidad
$(cat "$TMP_SECTIONS")

## 🎯 3. Matriz Rápida de Asignación de Cargas (Referencia)

| Carga / Servicio | Unidad Destino | Ruta / Punto de Montaje | Justificación Técnica |
| :--- | :--- | :--- | :--- |
| 🐧 **Sistema Operativo y Apps Base** | NVMe (\`/dev/nvme0n1\`) | \`/\` | Máxima velocidad secuencial y aleatoria (~2.6 GB/s). |
| 🤖 **Modelos Activos de Ollama** | SSD SATA (\`/dev/sdc1\`) | \`${BDEV_BASE_DATA:-$HOME}\` | Carga modelos de 4–8 GB en ~10 s sin saturar el NVMe. |
| 🧊 **Archivo Frío Modelos Ollama** | Pendrive USB (\`/dev/sda1\`) | \`${BDEV_COLD_STORAGE:-$HOME/storage}\` | Respaldo estático para liberar espacio en SSD. |
| ⏪ **Snapshots del Sistema** | Pendrive USB (\`/dev/sda2\`) | \`/efs/timeshift\` | Copias de seguridad del SO excluyendo \`/home\` y modelos. |
| 🔐 **Dotfiles, Bóveda y Notas** | Pendrive USB (\`/dev/sda3\`) | \`${BDEV_MIRROR_NOTES:-$HOME/notes}\` | Almacenamiento portátil cifrado y documentación. |
| 🗄️ **Almacenamiento Secundario / Archivo** | HDD SATA (\`/dev/sdb4\`) | \`/ebs/storage\` | Disco de 500 GB en \`ext4\` para respaldos y archivos fríos; vigilar SMART. |
MD

echo "✅ Informe principal generado en: $OUTPUT_FILE"

if mountpoint -q "$MIRROR_MOUNT"; then
    MIRROR_DIR="$MIRROR_MOUNT/docs"
    mkdir -p "$MIRROR_DIR"
    MIRROR_FILE="$MIRROR_DIR/$(basename "$OUTPUT_FILE")"
    cp -f "$OUTPUT_FILE" "$MIRROR_FILE"
    echo "🔄 Copia espejo sincronizada en: $MIRROR_FILE"
else
    echo "ℹ️ Pendrive no montado en $MIRROR_MOUNT; se omitió la copia espejo."
fi
