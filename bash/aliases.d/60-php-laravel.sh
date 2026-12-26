#!/usr/bin/env bash
# ==============================================================================
#  🔥 60-PHP-LARAVEL — PHP, ARTISAN, COMPOSER, SAIL Y LARA-NEW (INDEPENDIENTE)
# ==============================================================================

_laravel_new() {
    local OPTIND=1
    local services=""
    local run_migrations=false
    local install_api=false
    local use_pest=false
    local init_git=false
    local open_vscode=false
    local breeze_stack=""
    local app_port=80
    local db_port=3306
    local php_ver="84"
    local project_name=""
    local opt

    while getopts 's:v:p:d:b:atmgoh' opt; do
        case "$opt" in
            s)
                if [ -z "$services" ]; then
                    services="$OPTARG"
                else
                    services="${services},${OPTARG}"
                fi
                ;;
            v) php_ver="$OPTARG" ;;
            p) app_port="$OPTARG" ;;
            d) db_port="$OPTARG" ;;
            b) breeze_stack="$OPTARG" ;;
            a) install_api=true ;;
            t) use_pest=true ;;
            m) run_migrations=true ;;
            g) init_git=true ;;
            o) open_vscode=true ;;
            h)
                bdev-banner "LARA-NEW — CREADOR MAESTRO DE PROYECTOS LARAVEL SAIL" "Uso: lara-new [opciones] <nombre-proyecto>"
                bdev-section "⚙️ OPCIONES DE INFRAESTRUCTURA Y PHP"
                bdev-item "-s <servicios>" "Servicios Sail (mysql,pgsql,redis,mailpit,minio,meilisearch) [def: mysql]"
                bdev-item "-v <versión>" "Versión de PHP (82, 83, 84) [def: 84]"
                bdev-item "-p <puerto>" "Puerto HTTP de la aplicación [def: 80]"
                bdev-item "-d <puerto>" "Puerto expuesto de base de datos [def: 3306]"
                bdev-section "🧩 SCAFFOLDING Y HERRAMIENTAS"
                bdev-item "-a" "Configura API scaffolding (php artisan install:api)"
                bdev-item "-b <stack>" "Instala Laravel Breeze (blade|vue|react|api)"
                bdev-item "-t" "Instala Pest PHP como framework de testing"
                bdev-item "-m" "Espera a que la DB responda y ejecuta migrate"
                bdev-item "-g" "Inicializa repositorio Git con commit inicial limpio"
                bdev-item "-o" "Abre el proyecto en VS Code al finalizar"
                echo -e "\n  ${_BDEV_DIM}Ejemplo Fullstack: lara-new -s mysql,redis,mailpit -v 84 -p 8080 -b vue -t -m -g -o mi-app${_BDEV_NC}"
                echo -e "  ${_BDEV_DIM}Ejemplo API Rest:  lara-new -s pgsql,redis -v 84 -p 8000 -a -t -m -g mi-api${_BDEV_NC}\n"
                return 0
                ;;
            \?) return 1 ;;
        esac
    done

    shift $((OPTIND - 1))
    project_name="${1:-}"

    if [ -z "$project_name" ]; then
        bdev-err "Debes indicar el nombre del proyecto. Usa 'lara-new -h' para ver todas las opciones."
        return 1
    fi

    if [ -d "$project_name" ]; then
        bdev-err "El directorio '${project_name}' ya existe en $(pwd)."
        return 1
    fi

    [ -z "$services" ] && services="mysql"

    bdev-banner "CREANDO PROYECTO LARAVEL — ${project_name}" "PHP ${php_ver} • Servicios: ${services} • Puerto HTTP: ${app_port}"

    bdev-step 1 6 "Descargando esqueleto oficial de Laravel con Sail..."
    curl -fsSL "https://laravel.build/${project_name}?with=${services}&php=${php_ver}" | bash

    if [ ! -d "$project_name" ]; then
        bdev-err "Falló la creación del proyecto '${project_name}'."
        return 1
    fi

    cd "$project_name" || return 1

    bdev-step 2 6 "Configurando variables de entorno (.env) y puertos..."
    sed -i "s|APP_URL=http://localhost|APP_URL=http://localhost:${app_port}|" .env
    grep -q "^APP_PORT=" .env && sed -i "s|^APP_PORT=.*|APP_PORT=${app_port}|" .env || echo "APP_PORT=${app_port}" >> .env
    grep -q "^FORWARD_DB_PORT=" .env && sed -i "s|^FORWARD_DB_PORT=.*|FORWARD_DB_PORT=${db_port}|" .env || echo "FORWARD_DB_PORT=${db_port}" >> .env

    bdev-step 3 6 "Levantando contenedores Docker con Laravel Sail..."
    ./vendor/bin/sail up -d

    bdev-step 4 6 "Instalando paquetes y scaffolding seleccionado..."
    if [ "$install_api" = true ]; then
        bdev-info "Habilitando soporte API (Sanctum + routes/api.php)..."
        ./vendor/bin/sail artisan install:api --no-interaction
    fi

    if [ -n "$breeze_stack" ]; then
        bdev-info "Instalando Laravel Breeze (${breeze_stack})..."
        ./vendor/bin/sail composer require laravel/breeze --dev
        ./vendor/bin/sail artisan breeze:install "$breeze_stack" --no-interaction
    fi

    if [ "$use_pest" = true ]; then
        bdev-info "Instalando Pest PHP..."
        ./vendor/bin/sail composer require pestphp/pest pestphp/pest-plugin-laravel --dev --with-all-dependencies
        ./vendor/bin/sail php ./vendor/bin/pest --init
    fi

    bdev-step 5 6 "Verificando base de datos y migraciones..."
    if [ "$run_migrations" = true ]; then
        bdev-info "Esperando a que el motor de base de datos acepte conexiones..."
        local retries=0
        until ./vendor/bin/sail artisan migrate:status >/dev/null 2>&1 || [ $retries -ge 25 ]; do
            sleep 2
            retries=$((retries + 1))
        done
        ./vendor/bin/sail artisan migrate
    else
        bdev-info "Migraciones omitidas (usa 'sail-mig' cuando quieras ejecutarlas)."
    fi

    bdev-step 6 6 "Finalizando control de versiones y resumen..."
    if [ "$init_git" = true ]; then
        git init -q
        git add .
        git commit -qm "chore: initial Laravel ${php_ver} Sail setup"
        bdev-ok "Repositorio Git inicializado con commit base."
    fi

    ./vendor/bin/sail php artisan about
    bdev-divider
    bdev-ok "Proyecto '${project_name}' listo en: http://localhost:${app_port}"

    if [ "$open_vscode" = true ] && command -v code >/dev/null 2>&1; then
        bdev-info "Abriendo proyecto en Visual Studio Code..."
        code .
    fi
}
alias lara-new=_laravel_new

_sa_install_docker() {
    local action="${1:-}"
    local php_version="php${2:-84}"
    local composer_cmd=""

    case "$action" in
        i) composer_cmd="install" ;;
        u) composer_cmd="update" ;;
        *)
            bdev-warn "Uso: lara-idocker <i|u> [version-php, ej: 84]"
            return 1
            ;;
    esac

    bdev-banner "COMPOSER EN CONTENEDOR SAIL (${php_version})" "Ejecutando: composer ${composer_cmd} --ignore-platform-reqs"
    docker run --rm         -u "$(id -u):$(id -g)"         -v "$(pwd):/var/www/html"         -w /var/www/html         "laravelsail/${php_version}-composer:latest"         composer "$composer_cmd" --ignore-platform-reqs
    bdev-ok "Dependencias de Composer procesadas."
}
alias lara-idocker=_sa_install_docker

# Sail
alias sail='[ -f sail ] && bash sail || bash vendor/bin/sail'
alias sail-up='sail up -d'
alias sail-down='sail down'
alias sail-opt='sail artisan optimize'
alias sail-mig='sail artisan migrate'
alias sail-cls='sail artisan config:clear && sail artisan cache:clear && sail artisan route:clear'

# PHP / Artisan / Composer
alias lart='php artisan'
alias art='php artisan'
alias lam='php artisan migrate'
alias lafs='php artisan migrate:fresh --seed'
alias lat='php artisan test'
alias cr='composer require'
alias cu='composer update'
