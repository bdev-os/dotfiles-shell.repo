#!/usr/bin/env bash
set -euo pipefail

cd /ebs/data/dotfiles

# Verificar que exista el remoto origin
if ! git remote get-url origin >/dev/null 2>&1; then
    echo "❌ Error: No hay remoto 'origin' configurado. Créalo primero con: gh repo create bracodev/bdev-dotfiles --public --source=. --remote=origin"
    exit 1
fi

FILES=($(git ls-files --others --exclude-standard))
TOTAL=${#FILES[@]}

if [ "$TOTAL" -eq 0 ]; then
    echo "✅ No hay archivos nuevos sin rastrear para commitear."
    exit 0
fi

echo "🚀 Iniciando job de publicación gradual: $TOTAL archivos (intervalo: 2 minutos)"
echo "🕒 Inicio: $(date '+%Y-%m-%d %H:%M:%S')"

COUNT=1
for file in "${FILES[@]}"; do
    case "$file" in
        .gitignore) msg="🙈 chore(git): configure ignore rules for private modules and local docs" ;;
        .env.example) msg="🔧 chore(config): add public environment variables template" ;;
        LICENSE) msg="📄 chore(license): add MIT license" ;;
        README.md) msg="📝 docs(readme): add English project documentation" ;;
        README.es.md) msg="📝 docs(readme): add Spanish project documentation" ;;
        bash/.bash_aliases) msg="✨ feat(bash): add modular public and private alias loader" ;;
        bash/install-aliases.sh) msg="✨ feat(bash): add modular alias installer with backup and sync" ;;
        bash/aliases.d/00-core.sh) msg="💄 feat(core): add BDEV visual identity system and dynamic help" ;;
        bash/aliases.d/01-env.sh) msg="✨ feat(env): add dynamic environment loader and editor helper" ;;
        bash/aliases.d/05-prompt.sh) msg="💄 feat(prompt): add custom two-line BDEV Bash prompt with Git and clock" ;;
        bash/aliases.d/10-nav-cli.sh) msg="✨ feat(nav): add navigation, archive extract/compress and modern CLI aliases" ;;
        bash/aliases.d/20-git.sh) msg="✨ feat(git): add multi-account profile switcher and worktree helpers" ;;
        bash/aliases.d/30-docker-k8s.sh) msg="🐳 feat(containers): add Docker, Compose, Kubernetes and Helm aliases" ;;
        bash/aliases.d/40-aws-terraform.sh) msg="☁️ feat(cloud): add AWS CLI and Terraform productivity helpers" ;;
        bash/aliases.d/50-node-frameworks.sh) msg="✨ feat(node): add npm, pnpm, Vite, Astro and Next.js aliases" ;;
        bash/aliases.d/55-vue-quasar.sh) msg="✨ feat(vue): add Vue and Quasar CLI shortcuts" ;;
        bash/aliases.d/60-php-laravel.sh) msg="✨ feat(laravel): add advanced lara-new scaffolder, Sail and Artisan aliases" ;;
        bash/aliases.d/70-ssh-general.sh) msg="🔐 feat(ssh): add SSH agent and key management helpers" ;;
        bash/aliases.d/85-vscode-apps.sh) msg="✨ feat(apps): add VS Code and local AppImage launchers" ;;
        bash/aliases.d/90-opencode.sh) msg="🤖 feat(ai): add OpenCode CLI shortcuts" ;;
        bash/aliases.d/92-installers.sh) msg="📦 feat(installers): add BDEV tool installer catalog and version checker" ;;
        bash/aliases.d/95-system-audit.sh) msg="⚡ feat(system): add RAM cache optimizer and hardware audit wrappers" ;;
        scripts/audit-disks.sh) msg="✨ feat(audit): add storage SMART and benchmark Markdown report generator" ;;
        scripts/audit-hardware.sh) msg="✨ feat(audit): add CPU, RAM and GPU Markdown report generator" ;;
        scripts/test-dry-run.sh) msg="✅ test(ci): add sandbox dry-run suite and secret leak scanner" ;;
        docs/.gitkeep) msg="🔧 chore(docs): track docs directory placeholder" ;;
        *) msg="🔧 chore: add ${file}" ;;
    esac

    echo "------------------------------------------------------------"
    echo "[$COUNT/$TOTAL] $(date '+%H:%M:%S') -> Procesando: $file"
    git add "$file"
    git commit -m "$msg"
    git push -u origin main

    if [ "$COUNT" -lt "$TOTAL" ]; then
        echo "⏳ Esperando 2 minutos antes del siguiente archivo..."
        sleep 120
    fi
    COUNT=$((COUNT + 1))
done

echo "🎉 ¡Todos los archivos ($TOTAL) fueron commiteados y subidos a GitHub!"
rm -f /ebs/data/dotfiles/publish-commits-job.sh
