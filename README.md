# `bdev-dotfiles` — Modular Bash Environment & Hardware Audit Suite

[English](README.md) | [Español](README.es.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-cyan.svg)](LICENSE)
[![Shell: Bash](https://img.shields.io/badge/Shell-Bash_5%2B-purple.svg)](https://www.gnu.org/software/bash/)
[![Platform: Ubuntu/Debian](https://img.shields.io/badge/Platform-Ubuntu%20%7C%20Debian-blue.svg)](https://ubuntu.com)

A modular, theme-consistent shell framework for **Ubuntu/Debian** systems built around the **BRACODEV (`>_ BDEV`)** visual identity. It organizes aliases, functions, multi-account Git profiles, cloud/container workflows, quick tool installers, and hardware/storage audit scripts into independent, testable modules with strict separation between public code and private infrastructure.

---

## Repository Architecture

```text
bdev-dotfiles/
├── .env.example                 # Public environment template (no secrets)
├── .gitignore                   # Excludes .env, private.d/, and local reports
├── LICENSE                      # MIT License
├── README.md                    # English documentation
├── README.es.md                 # Spanish documentation
├── bash/
│   ├── .bash_aliases            # Main loader (sources aliases.d/ and private.d/)
│   ├── install-aliases.sh       # Modular installer with timestamped backups
│   ├── aliases.d/               # Public modules (loaded in numeric order)
│   │   ├── 00-core.sh           # BDEV color palette, banners, fresh, and dynamic bh help
│   │   ├── 01-env.sh            # Environment variable loader (.env) and editor helper
│   │   ├── 05-prompt.sh         # Two-line Bash PS1 prompt with Git commit & right clock
│   │   ├── 10-nav-cli.sh        # Navigation, extract/compress, apt, and modern CLI tools
│   │   ├── 20-git.sh            # Multi-account Git switcher and worktree helpers
│   │   ├── 30-docker-k8s.sh     # Docker, Compose, healthchecks, Kubernetes, and Helm
│   │   ├── 40-aws-terraform.sh  # AWS CLI (EC2, RDS, Lambda, Logs, SSM) & Terraform
│   │   ├── 50-node-frameworks.sh# npm, pnpm, Vite, Astro, and Next.js shortcuts
│   │   ├── 55-vue-quasar.sh     # Vue and Quasar CLI shortcuts
│   │   ├── 60-php-laravel.sh    # PHP, Artisan, Composer, Sail, and lara-new scaffolder
│   │   ├── 70-ssh-general.sh    # SSH agent and key management helpers
│   │   ├── 85-vscode-apps.sh    # VS Code and local AppImage launchers
│   │   ├── 90-opencode.sh       # OpenCode CLI shortcuts
│   │   ├── 92-installers.sh     # Quick tool installer catalog (bdev-install / bdev-check)
│   │   └── 95-system-audit.sh   # Kernel RAM optimizer and hardware/disk audit wrappers
│   └── private.d/               # Local private modules (git-ignored in public repo)
├── scripts/
│   ├── audit-disks.sh           # Storage SMART & benchmark Markdown generator
│   ├── audit-hardware.sh        # CPU, RAM, Swap & GPU Markdown generator
│   └── test-dry-run.sh          # Sandboxed dry-run test suite & secret leak scanner
└── docs/                        # Generated local audit reports (git-ignored)
```

---

## Quickstart & Installation

### 1. Clone and Configure Environment
```bash
git clone https://github.com/bracodev/bdev-dotfiles.git
cd bdev-dotfiles
cp .env.example .env
chmod 600 .env
```
Edit `.env` to define your base paths (`BDEV_BASE_DATA`, `BDEV_MIRROR_NOTES`) and Git profiles (`BDEV_GIT_PROFILE_*`).

### 2. Install Modular Aliases
```bash
chmod +x bash/install-aliases.sh scripts/*.sh
bash bash/install-aliases.sh
source ~/.bashrc
```
The installer creates a timestamped backup of any existing `~/.bash_aliases` file, syncs public modules into `~/.bash_aliases.d/`, syncs any private modules from `bash/private.d/` into `~/.bash_aliases.private.d/`, and ensures `~/.bashrc` loads them automatically.

---

## Core Commands Reference

### Shell Identity, Navigation & System
| Command | Description |
| :--- | :--- |
| `bh` / `bh all` / `bh <filter>` | Interactive command guide (summary, full inventory, or keyword filter) |
| `fresh` / `reload` | Sync updated modules from repo and reload current Bash session |
| `extract <file>` / `compress <out> <in>` | Universal archive extraction and creation (`.tar.gz`, `.zip`, `.7z`, `.xz`, etc.) |
| `ram-clean` | Flushes kernel page/dentry/inode caches and reports recovered MB |
| `audit-disks` / `audit-hardware` / `audit-all` | Generates detailed Markdown hardware and storage diagnostics |

### Multi-Account Git & Worktrees
Define profiles in `.env` using the format `BDEV_GIT_PROFILE_<ALIAS>="Name|email|ssh_key_path"`:
* `git-profiles`: Lists all configured Git profiles.
* `git-use <alias>`: Sets local `user.name`, `user.email`, and `core.sshCommand` in the current repository.
* `git-clone <alias> <url> [dir]`: Clones a repository using the selected profile SSH key and configures its identity.
* `gwa` / `gwl` / `gwr`: Add, list, and remove Git worktrees.

### Tool Installers & Version Checker
* `bdev-install` (`binstall`): Interactive installer catalog for `opencode`, `nvm`, `pnpm`, `bun`, `yarn`, `ollama`, `warp`, `wave`, `yazi`, `astro`, `vue`, `quasar`, and `laravel`.
* `bdev-check` (`bcheck`): Audits installed versions across all supported CLI tools and frameworks.
* `lara-new -h`: Scaffolds a Laravel Sail project with custom PHP version, services, Breeze stack, database readiness check, Git init, and VS Code launch.

---

## Public vs. Private Overlay Workflow

1. **Public Repository (`main`):** Tracks `bash/aliases.d/`, `scripts/`, `.env.example`, and documentation while ignoring `.env`, `bash/private.d/`, and `docs/*.md`.
2. **Private Fork / Local Overlay:** Place client-specific SSH aliases or private server helpers inside `bash/private.d/*.sh`. They are automatically loaded after `aliases.d/` without risking accidental exposure in public commits.

---

## Automated Dry-Run Testing

Before committing changes, run the sandboxed test suite to verify syntax, module loading, command behavior, and zero leakage of private data:

```bash
bash scripts/test-dry-run.sh
```

---

## Author & Attribution

* **Author:** Brayan Rincón ([BRACODEV](https://github.com/bracodev) / `>_ BDEV`) `<dev@braco.dev>`

```bibtex
@misc{rincon2026bdevdotfiles,
  author       = {Rincón, Brayan},
  title        = {bdev-dotfiles: Modular Bash Environment and Hardware Audit Suite},
  year         = {2026},
  publisher    = {BRACODEV / BDEV},
  email        = {dev@braco.dev},
  howpublished = {https://github.com/bracodev/bdev-dotfiles}
}
```

---

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
