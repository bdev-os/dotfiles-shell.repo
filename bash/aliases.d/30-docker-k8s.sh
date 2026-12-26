#!/usr/bin/env bash
# ==============================================================================
#  🐳 30-DOCKER-K8S — DOCKER, COMPOSE, HEALTHCHECKS, KUBERNETES Y HELM
# ==============================================================================

alias d='docker'
alias dc='docker compose'
alias dcu='docker compose up -d'
alias dcd='docker compose down'
alias dcl='docker compose logs -f'
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
alias dclean='docker system prune -f'
alias dcw='docker compose up --wait'

wait-healthy() {
    local container="${1:-}"
    local timeout="${2:-120}"
    local elapsed=0

    if [ -z "$container" ]; then
        bdev-warn "Uso: wait-healthy <nombre-contenedor> [timeout]"
        return 1
    fi

    bdev-info "Esperando a que '${container}' esté healthy (máx ${timeout}s)..."
    while [ "$elapsed" -lt "$timeout" ]; do
        local status
        status=$(docker inspect -f '{{.State.Health.Status}}' "$container" 2>/dev/null)
        if [ "$status" = "healthy" ]; then
            bdev-ok "'${container}' está healthy."
            return 0
        fi
        sleep 3
        elapsed=$((elapsed + 3))
    done
    bdev-err "Timeout: '${container}' no alcanzó estado healthy."
    docker logs --tail 20 "$container" 2>/dev/null
    return 1
}

docker-errors() {
    local container="${1:?Uso: docker-errors <contenedor> [líneas]}"
    local lines="${2:-50}"
    docker logs --tail "$lines" "$container" 2>&1 | grep -iE 'error|exception|fatal|panic' || bdev-info "Sin errores recientes."
}

# Kubernetes
alias k='kubectl'
alias kgp='kubectl get pods'
alias kga='kubectl get all'
alias kgs='kubectl get svc'
alias kgn='kubectl get nodes'
alias kgd='kubectl get deployments'
alias kd='kubectl describe'
alias kl='kubectl logs'
alias kx='kubectl exec -it'
alias kaf='kubectl apply -f'
alias kdf='kubectl delete -f'

kctx() {
    if command -v fzf >/dev/null 2>&1; then
        local ctx
        ctx=$(kubectl config get-contexts -o name | fzf --prompt="Contexto> ")
        [ -n "$ctx" ] && kubectl config use-context "$ctx"
    else
        kubectl config current-context
        bdev-info "Instala fzf para selección interactiva"
    fi
}

kns() {
    if command -v fzf >/dev/null 2>&1; then
        local ns
        ns=$(kubectl get namespaces -o name | cut -d/ -f2 | fzf --prompt="Namespace> ")
        [ -n "$ns" ] && kubectl config set-context --current --namespace="$ns"
    else
        kubectl config view --minify --output 'jsonpath={..namespace}'; echo
        bdev-info "Instala fzf para selección interactiva"
    fi
}

k8s-wait() {
    local deploy="${1:?Uso: k8s-wait <deployment> [namespace] [timeout]}"
    local ns="${2:-default}"
    local timeout="${3:-120s}"
    kubectl rollout status "deployment/${deploy}" -n "$ns" --timeout="$timeout"
}

# Helm
alias hls='helm list -A'
alias hup='helm upgrade --install'
alias hst='helm status'
alias hhist='helm history'
alias hroll='helm rollback'

if command -v kubectl >/dev/null 2>&1; then
    # shellcheck disable=SC1090
    source <(kubectl completion bash)
    complete -F __start_kubectl k
fi
