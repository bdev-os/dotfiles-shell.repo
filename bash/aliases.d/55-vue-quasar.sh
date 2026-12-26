#!/usr/bin/env bash
# ==============================================================================
#  💚 55-VUE-QUASAR — VUE CLI Y QUASAR FRAMEWORK (INDEPENDIENTE)
# ==============================================================================

# Vue CLI
alias vue='npx @vue/cli'
alias vued='npx @vue/cli-service dev'
alias vueb='npx @vue/cli-service build'

# Quasar CLI
quasar() {
    if command -v quasar >/dev/null 2>&1 && [ "$(type -t quasar)" = "file" ]; then
        command quasar "$@"
    else
        npx @quasar/cli "$@"
    fi
}
alias qd='quasar dev'
alias qb='quasar build'
alias qc='npm init quasar'
alias qi='quasar info'
