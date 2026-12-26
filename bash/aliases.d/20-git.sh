#!/usr/bin/env bash
# ==============================================================================
#  🌿 20-GIT — FLUJO DIARIO, WORKTREES, REBASE E IDENTIDADES MULTI-CUENTA (.ENV)
# ==============================================================================

alias gs='git status -s'
alias ga='git add'
alias gaa='git add .'
alias gc='git commit -m'
alias gca='git commit --amend'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gb='git branch'
alias gp='git push'
alias gpl='git pull'
alias gl='git log --oneline --graph --decorate -n 15'
alias gd='git diff'
alias gst='git stash'
alias gstp='git stash pop'
alias gpf='git push --force-with-lease'

# Worktrees
gwl() { git worktree list; }

gwa() {
    if [ -z "${1:-}" ]; then
        bdev-warn "Uso: gwa <rama> [directorio-base]"
        return 1
    fi
    local branch="$1"
    local base="${2:-../$(basename "$(git rev-parse --show-toplevel)")-worktrees}"
    local target="${base}/${branch}"

    git worktree add "$target" "$branch" 2>/dev/null || git worktree add -b "$branch" "$target"
    cd "$target" || return 1
    bdev-ok "Worktree listo en: ${target}"
}

gwr() {
    if [ -z "${1:-}" ]; then
        bdev-warn "Uso: gwr <rama|ruta-del-worktree>"
        return 1
    fi
    local target="$1"
    if [ -d "$target" ]; then
        git worktree remove "$target"
    else
        local path
        path=$(git worktree list --porcelain | awk -v b="$target" '/^worktree /{p=$2} /^branch /{if ($2 == "refs/heads/" b) print p}')
        if [ -n "$path" ]; then
            git worktree remove "$path"
        else
            bdev-err "No se encontró worktree para: ${target}"
            return 1
        fi
    fi
}

gwp() {
    git worktree prune -v
    bdev-ok "Worktrees obsoletos limpiados."
}

# Rebase
rbi() {
    local n="${1:-5}"
    git rebase -i "HEAD~${n}"
}
alias rbc='git rebase --continue'
alias rba='git rebase --abort'

# ==============================================================================
# 🪪 MOTOR DINÁMICO DE IDENTIDADES GIT (LEE PERFILES DESDE .env)
# Formato en .env: BDEV_GIT_PROFILE_<CLAVE>="Nombre|Email|RutaLlaveSSH"
# ==============================================================================

alias gitwho='bdev-info "Nombre: $(git config user.name) | Email: $(git config user.email) | SSH: $(git config core.sshCommand || echo default)"'

gitid() {
    if [ -z "${1:-}" ] || [ -z "${2:-}" ]; then
        bdev-warn "Uso: gitid \"Tu Nombre\" \"tu@email.com\" [\$HOME/.ssh/llave_opcional]"
        return 1
    fi
    git config --local user.name "$1"
    git config --local user.email "$2"
    if [ -n "${3:-}" ]; then
        git config --local core.sshCommand "ssh -i $3 -o IdentitiesOnly=yes"
    fi
    bdev-ok "Identidad local aplicada:"
    gitwho
}

# Lista todos los perfiles definidos en .env (BDEV_GIT_PROFILE_*)
git-profiles() {
    bdev-banner "PERFILES GIT CONFIGURADOS EN .ENV" "Usa: git-use <perfil>  o  git-clone <perfil> <url> [carpeta]"
    local var_name key raw_val p_name p_email p_key
    local found=0
    while IFS='=' read -r var_name _; do
        [[ "$var_name" != BDEV_GIT_PROFILE_* ]] && continue
        key="${var_name#BDEV_GIT_PROFILE_}"
        key="${key,,}"
        raw_val="${!var_name:-}"
        [ -z "$raw_val" ] && continue
        IFS='|' read -r p_name p_email p_key <<< "$raw_val"
        bdev-item "$key" "${p_name} <${p_email}> (${p_key})"
        found=1
    done < <(compgen -v BDEV_GIT_PROFILE_ | awk '{print $1"="}')

    if [ "$found" -eq 0 ]; then
        bdev-warn "No hay perfiles BDEV_GIT_PROFILE_* activos en tu .env"
    fi
    echo -e ""
}

# Aplica al repositorio actual cualquier perfil definido en .env
# Uso: git-use <perfil> (ej: git-use bracodev | git-use bdev | git-use alejo)
git-use() {
    local profile="${1:-}"
    if [ -z "$profile" ]; then
        git-profiles
        return 0
    fi
    local var_name="BDEV_GIT_PROFILE_${profile^^}"
    local raw_val="${!var_name:-}"
    if [ -z "$raw_val" ]; then
        bdev-err "El perfil '${profile}' no está definido (${var_name}) en .env."
        git-profiles
        return 1
    fi
    local p_name p_email p_key
    IFS='|' read -r p_name p_email p_key <<< "$raw_val"
    p_key="${p_key/#\~/$HOME}"
    gitid "$p_name" "$p_email" "$p_key"
}

gcloneid() {
    if [ -z "${1:-}" ] || [ -z "${2:-}" ] || [ -z "${3:-}" ] || [ -z "${4:-}" ]; then
        bdev-warn "Uso: gcloneid <git@github.com:user/repo.git> \"Nombre\" \"email\" \"\$HOME/.ssh/llave\" [carpeta]"
        return 1
    fi

    local repo_url="$1"
    local git_name="$2"
    local git_email="$3"
    local ssh_key="$4"
    local target_dir="${5:-$(basename "$repo_url" .git)}"

    GIT_SSH_COMMAND="ssh -i $ssh_key -o IdentitiesOnly=yes" git clone "$repo_url" "$target_dir" || return 1

    cd "$target_dir" || return 1
    git config --local user.name "$git_name"
    git config --local user.email "$git_email"
    git config --local core.sshCommand "ssh -i $ssh_key -o IdentitiesOnly=yes"

    bdev-ok "Clonado en '$target_dir' con identidad:"
    gitwho
}

# Clona cualquier repositorio usando directamente el nombre de un perfil de .env
# Uso: git-clone <perfil> <url-repo> [carpeta]
git-clone() {
    local profile="${1:-}"
    local repo_url="${2:-}"
    local target_dir="${3:-}"

    if [ -z "$profile" ] || [ -z "$repo_url" ]; then
        bdev-warn "Uso: git-clone <perfil> <git@github.com:user/repo.git> [carpeta]"
        git-profiles
        return 1
    fi

    local var_name="BDEV_GIT_PROFILE_${profile^^}"
    local raw_val="${!var_name:-}"
    if [ -z "$raw_val" ]; then
        bdev-err "El perfil '${profile}' no está definido (${var_name}) en .env."
        return 1
    fi

    local p_name p_email p_key
    IFS='|' read -r p_name p_email p_key <<< "$raw_val"
    p_key="${p_key/#\~/$HOME}"
    gcloneid "$repo_url" "$p_name" "$p_email" "$p_key" "$target_dir"
}

# Atajos directos para tus cuentas principales
alias git-main='git-use bracodev'
alias git-bdev='git-use bdev'
alias git-alejo='git-use alejo'

clone-main()  { git-clone bracodev "${1:?Uso: clone-main <url> [dir]}" "${2:-}"; }
clone-bdev()  { git-clone bdev "${1:?Uso: clone-bdev <url> [dir]}" "${2:-}"; }
clone-alejo() { git-clone alejo "${1:?Uso: clone-alejo <url> [dir]}" "${2:-}"; }

_git_clone_ssh() {
    if [ -z "${1:-}" ] || [ -z "${2:-}" ]; then
        bdev-warn "Uso: git-clone-ssh <nombre-clave-ssh> <url-repositorio> [directorio-destino]"
        return 1
    fi
    local key_path="$HOME/.ssh/$1"
    if [ ! -f "$key_path" ]; then
        bdev-err "No se encontró la clave SSH: $key_path"
        return 1
    fi
    GIT_SSH_COMMAND="ssh -i '$key_path' -o IdentitiesOnly=yes" git clone "$2" ${3:+"$3"}
}
alias git-clone-ssh=_git_clone_ssh
