# ==============================================================================
# 🎨 PROMPT DE BASH PERSONALIZADO — IDENTIDAD BRACODEV (05-prompt.sh)
# ==============================================================================

_bdev_prompt_git_info() {
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
    local branch commit dirty=""
    branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)
    commit=$(git rev-parse --short HEAD 2>/dev/null)
    if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
        dirty="*"
    fi
    if [ -n "$branch" ]; then
        if [ -n "$commit" ]; then
            printf " \001\033[38;5;213m\002🌿 %s%s \001\033[38;5;245m\002(%s)\001\033[0m\002" "$branch" "$dirty" "$commit"
        else
            printf " \001\033[38;5;213m\002🌿 %s%s\001\033[0m\002" "$branch" "$dirty"
        fi
    fi
}

_bdev_build_prompt() {
    local exit_code=$?

    local c_purple='\[\033[38;5;141m\]'
    local c_cyan='\[\033[38;5;51m\]'
    local c_white='\[\033[1;37m\]'
    local c_red='\[\033[38;5;203m\]'
    local c_badge='\[\033[48;5;37m\033[1;37m\]'
    local c_clock='\[\033[48;5;141m\033[1;30m\]'
    local c_reset='\[\033[0m\]'

    local user_host="${USER}@${HOSTNAME}"
    local dir_display="${PWD/#$HOME/\~}"
    local time_str
    time_str=$(date +"%I:%M:%S %p")

    local git_plain=""
    local git_extra_cols=0
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        local br cm dt=""
        br=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)
        cm=$(git rev-parse --short HEAD 2>/dev/null)
        [ -n "$(git status --porcelain 2>/dev/null)" ] && dt="*"
        if [ -n "$br" ]; then
            git_plain=" 🌿 ${br}${dt}${cm:+ ($cm)}"
            git_extra_cols=1
        fi
    fi

    local cols
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-80}")
    local right_len=$(( ${#time_str} + 2 ))
    # Ancho fijo izquierdo: "╭─ #  BDEV  " (12) + user_host + " 📁 " (4 visual)
    local fixed_left=$(( 12 + ${#user_host} + 4 ))
    local git_len=$(( ${#git_plain} + git_extra_cols ))
    local max_dir_len=$(( cols - fixed_left - git_len - right_len - 2 ))

    # Recortar path a .../carpeta_actual si la pantalla es estrecha
    if [ "$max_dir_len" -lt 10 ]; then
        dir_display=".../${PWD##*/}"
        [ "$PWD" = "/" ] && dir_display="/"
        [ "$PWD" = "$HOME" ] && dir_display="~"
    elif [ "${#dir_display}" -gt "$max_dir_len" ]; then
        local base_name="${PWD##*/}"
        [ -z "$base_name" ] && base_name="/"
        if [ $(( ${#base_name} + 4 )) -le "$max_dir_len" ]; then
            dir_display=".../${base_name}"
        else
            dir_display=".../${base_name:0:$((max_dir_len - 4))}"
        fi
    fi

    local left_len=$(( fixed_left + ${#dir_display} + git_len ))
    local pad_len=$(( cols - left_len - right_len ))
    [ "$pad_len" -lt 1 ] && pad_len=1
    local padding
    padding=$(printf '%*s' "$pad_len" '')

    local git_part
    git_part=$(_bdev_prompt_git_info)

    local arrow
    if [ "$exit_code" -eq 0 ]; then
        arrow="${c_cyan}❯${c_reset}"
    else
        arrow="${c_red}[${exit_code}] ❯${c_reset}"
    fi

    PS1="\n${c_purple}╭─ ${c_purple}# ${c_badge} BDEV ${c_reset} ${c_cyan}${user_host}${c_reset} ${c_cyan}📁${c_reset} ${c_white}${dir_display}${c_reset}${git_part}${padding}${c_clock} ${time_str} ${c_reset}\n${c_purple}╰─${arrow} "
}

PROMPT_COMMAND="_bdev_build_prompt"
