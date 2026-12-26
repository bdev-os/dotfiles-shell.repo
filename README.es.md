# `bdev-dotfiles` — Entorno Modular de Bash y Suite de Auditoría de Hardware

[English](README.md) | [Español](README.es.md)

[![Licencia: MIT](https://img.shields.io/badge/Licencia-MIT-cyan.svg)](LICENSE)
[![Shell: Bash](https://img.shields.io/badge/Shell-Bash_5%2B-purple.svg)](https://www.gnu.org/software/bash/)
[![Plataforma: Ubuntu/Debian](https://img.shields.io/badge/Plataforma-Ubuntu%20%7C%20Debian-blue.svg)](https://ubuntu.com)

Framework modular para terminal en sistemas **Ubuntu/Debian** diseñado bajo la identidad visual **BRACODEV (`>_ BDEV`)**. Organiza alias, funciones, perfiles multi-cuenta de Git, flujos de contenedores/nube, instaladores rápidos y scripts de auditoría de discos y hardware en módulos independientes y verificables, manteniendo una separación estricta entre el código público y la infraestructura privada.

---

## Arquitectura del Repositorio

```text
bdev-dotfiles/
├── .env.example                 # Plantilla pública de variables de entorno (sin secretos)
├── .gitignore                   # Excluye .env, private.d/ y reportes locales
├── LICENSE                      # Licencia MIT
├── README.md                    # Documentación en inglés
├── README.es.md                 # Documentación en español
├── bash/
│   ├── .bash_aliases            # Cargador principal (lee aliases.d/ y private.d/)
│   ├── install-aliases.sh       # Instalador modular con respaldos automáticos
│   ├── aliases.d/               # Módulos públicos (cargados en orden numérico)
│   │   ├── 00-core.sh           # Paleta BDEV, banners, fresh y ayuda dinámica bh
│   │   ├── 01-env.sh            # Cargador de variables (.env) y acceso rápido a edición
│   │   ├── 05-prompt.sh         # Prompt PS1 de dos líneas con rama/commit Git y reloj
│   │   ├── 10-nav-cli.sh        # Navegación, extract/compress, apt y CLI moderna
│   │   ├── 20-git.sh            # Selector multi-cuenta de Git y gestión de worktrees
│   │   ├── 30-docker-k8s.sh     # Docker, Compose, healthchecks, Kubernetes y Helm
│   │   ├── 40-aws-terraform.sh  # AWS CLI (EC2, RDS, Lambda, Logs, SSM) y Terraform
│   │   ├── 50-node-frameworks.sh# Atajos para npm, pnpm, Vite, Astro y Next.js
│   │   ├── 55-vue-quasar.sh     # Atajos independientes para Vue y Quasar CLI
│   │   ├── 60-php-laravel.sh    # PHP, Artisan, Composer, Sail y creador lara-new
│   │   ├── 70-ssh-general.sh    # Agente SSH y gestión general de llaves
│   │   ├── 85-vscode-apps.sh    # Lanzadores de VS Code y AppImages locales
│   │   ├── 90-opencode.sh       # Atajos independientes para OpenCode CLI
│   │   ├── 92-installers.sh     # Catálogo de instaladores (bdev-install / bdev-check)
│   │   └── 95-system-audit.sh   # Optimizador de RAM y lanzadores de auditoría
│   └── private.d/               # Módulos privados locales (ignorados por Git en público)
├── scripts/
│   ├── audit-disks.sh           # Generador de informes Markdown SMART y velocidad
│   ├── audit-hardware.sh        # Generador de informes Markdown de CPU, RAM y GPU
│   └── test-dry-run.sh          # Suite de pruebas en sandbox y escáner de fugas
└── docs/                        # Reportes locales de auditoría (ignorados por Git)
```

---

## Inicio Rápido e Instalación

### 1. Clonar y Configurar Variables de Entorno
```bash
git clone https://github.com/bracodev/bdev-dotfiles.git
cd bdev-dotfiles
cp .env.example .env
chmod 600 .env
```
Edita `.env` para definir tus rutas base (`BDEV_BASE_DATA`, `BDEV_MIRROR_NOTES`) y tus perfiles de Git (`BDEV_GIT_PROFILE_*`).

### 2. Instalar los Módulos de Alias
```bash
chmod +x bash/install-aliases.sh scripts/*.sh
bash bash/install-aliases.sh
source ~/.bashrc
```
El instalador crea un respaldo con marca de tiempo de tu `~/.bash_aliases` anterior, sincroniza los módulos públicos hacia `~/.bash_aliases.d/`, sincroniza los módulos privados de `bash/private.d/` hacia `~/.bash_aliases.private.d/` y asegura su carga automática en `~/.bashrc`.

---

## Referencia de Comandos Principales

### Identidad Visual, Navegación y Sistema
| Comando | Descripción |
| :--- | :--- |
| `bh` / `bh all` / `bh <filtro>` | Guía interactiva de comandos (resumen, inventario completo o filtro) |
| `fresh` / `reload` | Sincroniza módulos actualizados desde el repo y recarga la sesión Bash |
| `extract <arch>` / `compress <out> <in>` | Extracción y compresión universal (`.tar.gz`, `.zip`, `.7z`, `.xz`, etc.) |
| `ram-clean` | Libera cachés de página/inodos del kernel y reporta los MB recuperados |
| `audit-disks` / `audit-hardware` / `audit-all` | Genera diagnósticos técnicos detallados en formato Markdown |

### Git Multi-Cuenta y Worktrees
Define perfiles en `.env` usando el formato `BDEV_GIT_PROFILE_<ALIAS>="Nombre|email|ruta_llave_ssh"`:
* `git-profiles`: Lista todas las cuentas de Git configuradas.
* `git-use <alias>`: Configura `user.name`, `user.email` y `core.sshCommand` localmente en el repositorio actual.
* `git-clone <alias> <url> [dir]`: Clona un repositorio usando la llave SSH del perfil elegido y deja configurada su identidad.
* `gwa` / `gwl` / `gwr`: Añadir, listar y eliminar *worktrees* de Git.

### Instaladores Rápidos y Verificador de Versiones
* `bdev-install` (`binstall`): Catálogo interactivo para instalar `opencode`, `nvm`, `pnpm`, `bun`, `yarn`, `ollama`, `warp`, `wave`, `yazi`, `astro`, `vue`, `quasar` y `laravel`.
* `bdev-check` (`bcheck`): Audita las versiones instaladas de todas las herramientas y frameworks soportados.
* `lara-new -h`: Crea proyectos Laravel Sail configurando versión de PHP, servicios, Laravel Breeze, espera real de base de datos para migraciones, commit inicial en Git y apertura en VS Code.

---

## Flujo Público vs. Capa Privada

1. **Repositorio Público (`main`):** Rastrea `bash/aliases.d/`, `scripts/`, `.env.example` y la documentación, ignorando `.env`, `bash/private.d/` y `docs/*.md`.
2. **Fork Privado / Capa Local:** Coloca tus alias SSH de clientes o servidores privados dentro de `bash/private.d/*.sh`. Se cargan automáticamente después de `aliases.d/` sin riesgo de filtrarse en commits públicos.

---

## Pruebas Automatizadas (Dry-Run)

Antes de confirmar cambios en Git, ejecuta la suite aislada en sandbox para verificar sintaxis, carga de módulos, comportamiento de comandos y ausencia de datos privados:

```bash
bash scripts/test-dry-run.sh
```

---

## Autor y Atribución

* **Autor:** Brayan Rincón ([BRACODEV](https://github.com/bracodev) / `>_ BDEV`) `<dev@braco.dev>`

```bibtex
@misc{rincon2026bdevdotfiles,
  author       = {Rincón, Brayan},
  title        = {bdev-dotfiles: Entorno Modular de Bash y Suite de Auditoría de Hardware},
  year         = {2026},
  publisher    = {BRACODEV / BDEV},
  email        = {dev@braco.dev},
  howpublished = {https://github.com/bracodev/bdev-dotfiles}
}
```

---

## Licencia

Este proyecto está bajo la **Licencia MIT** — consulta el archivo [LICENSE](LICENSE) para más detalles.
