#!/usr/bin/env bash
# ==============================================================================
#  ☁️ 40-AWS-TERRAFORM — AWS CLI (EC2, RDS, LAMBDA, CW, SSM) Y TERRAFORM
# ==============================================================================

aws-whoami() {
    aws sts get-caller-identity --output table
}

aws-s3-ls() {
    if [ -z "${1:-}" ]; then
        bdev-warn "Uso: aws-s3-ls <bucket> [prefijo]"
        return 1
    fi
    aws s3 ls "s3://$1/${2:-}" --human-readable --summarize
}

aws-s3-sync() {
    if [ -z "${1:-}" ] || [ -z "${2:-}" ]; then
        bdev-warn "Uso: aws-s3-sync <origen-local|s3://bucket> <destino-s3|local> [--delete]"
        return 1
    fi
    aws s3 sync "$1" "$2" ${3:-} --human-readable
}

aws-ec2-ls() {
    aws ec2 describe-instances         --query 'Reservations[*].Instances[*].[InstanceId,State.Name,InstanceType,PrivateIpAddress,PublicIpAddress,Tags[?Key==`Name`].Value|[0]]'         --output table
}

aws-cf-ls() {
    aws cloudformation list-stacks         --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE UPDATE_ROLLBACK_COMPLETE         --query 'StackSummaries[*].[StackName,StackStatus,LastUpdatedTime]'         --output table
}

aws-cf-ss() {
    if [ -z "${1:-}" ]; then
        bdev-warn "Uso: aws-cf-ss <nombre-stack>"
        return 1
    fi
    aws cloudformation describe-stacks --stack-name "$1"         --query 'Stacks[0].[StackName,StackStatus,Outputs]' --output table
    bdev-section "Eventos recientes"
    aws cloudformation describe-stack-events --stack-name "$1"         --query 'StackEvents[0:10].[Timestamp,ResourceStatus,ResourceType,LogicalResourceId]' --output table
}

aws-logs() {
    if [ -z "${1:-}" ]; then
        bdev-warn "Uso: aws-logs <grupo-log> [patrón-filtro]"
        return 1
    fi
    aws logs tail "$1" --follow ${2:+--filter-pattern "$2"}
}

aws-open-port() {
    if [ -z "${1:-}" ] || [ -z "${2:-}" ]; then
        bdev-warn "Uso: aws-open-port <sg-id> <puerto> [tcp|udp]"
        return 1
    fi
    local sg="$1"
    local port="$2"
    local proto="${3:-tcp}"
    local my_ip
    my_ip=$(curl -s ifconfig.me)/32

    aws ec2 authorize-security-group-ingress         --group-id "$sg"         --protocol "$proto"         --port "$port"         --cidr "$my_ip"         --output table
    bdev-ok "Puerto ${port}/${proto} abierto para ${my_ip} en ${sg}"
}

aws-ec2-cpu() {
    local instance_id="${1:?Uso: aws-ec2-cpu <instance-id> [horas] [periodo]}"
    local hours="${2:-24}"
    local period="${3:-3600}"
    local end_time start_time

    end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    start_time=$(date -u -d "${hours} hours ago" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null ||                  date -u -d "@$(($(date +%s) - hours * 3600))" +"%Y-%m-%dT%H:%M:%SZ")

    bdev-info "CPU de ${instance_id} (últimas ${hours}h)"
    aws cloudwatch get-metric-statistics         --namespace AWS/EC2         --metric-name CPUUtilization         --dimensions Name=InstanceId,Value="$instance_id"         --start-time "$start_time"         --end-time "$end_time"         --period "$period"         --statistics Average,Maximum         --query 'sort_by(Datapoints,&Timestamp)[*].[Timestamp,Average,Maximum]'         --output table
}

aws-ec2-net() {
    local instance_id="${1:?Uso: aws-ec2-net <instance-id> [horas]}"
    local hours="${2:-24}"
    local end_time start_time

    end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    start_time=$(date -u -d "${hours} hours ago" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null ||                  date -u -d "@$(($(date +%s) - hours * 3600))" +"%Y-%m-%dT%H:%M:%SZ")

    bdev-info "Red de ${instance_id} (últimas ${hours}h)"
    for metric in NetworkIn NetworkOut; do
        bdev-section "$metric"
        aws cloudwatch get-metric-statistics             --namespace AWS/EC2             --metric-name "$metric"             --dimensions Name=InstanceId,Value="$instance_id"             --start-time "$start_time"             --end-time "$end_time"             --period 3600             --statistics Sum             --query 'sort_by(Datapoints,&Timestamp)[*].[Timestamp,Sum]'             --output table
    done
}

aws-ec2-metrics() {
    local instance_id="${1:?Uso: aws-ec2-metrics <instance-id>}"
    aws cloudwatch list-metrics         --namespace AWS/EC2         --dimensions Name=InstanceId,Value="$instance_id"         --query 'Metrics[*].MetricName'         --output text | tr '\t' '\n' | sort -u
}

aws-rds-cpu() {
    local db_id="${1:?Uso: aws-rds-cpu <db-instance-id> [horas] [periodo]}"
    local hours="${2:-24}"
    local period="${3:-300}"
    local end_time start_time

    end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    start_time=$(date -u -d "${hours} hours ago" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null ||                  date -u -d "@$(($(date +%s) - hours * 3600))" +"%Y-%m-%dT%H:%M:%SZ")

    bdev-info "CPU de RDS ${db_id} (últimas ${hours}h)"
    aws cloudwatch get-metric-statistics         --namespace AWS/RDS         --metric-name CPUUtilization         --dimensions Name=DBInstanceIdentifier,Value="$db_id"         --start-time "$start_time"         --end-time "$end_time"         --period "$period"         --statistics Average,Maximum         --query 'sort_by(Datapoints,&Timestamp)[*].[Timestamp,Average,Maximum]'         --output table
}

aws-rds-status() {
    local db_id="${1:?Uso: aws-rds-status <db-instance-id> [horas]}"
    local hours="${2:-6}"
    local end_time start_time

    end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    start_time=$(date -u -d "${hours} hours ago" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null ||                  date -u -d "@$(($(date +%s) - hours * 3600))" +"%Y-%m-%dT%H:%M:%SZ")

    local metrics=(
        "FreeableMemory:Average"
        "FreeStorageSpace:Average"
        "DatabaseConnections:Average"
        "ReadIOPS:Average"
        "WriteIOPS:Average"
    )

    bdev-info "Estado de RDS ${db_id} (últimas ${hours}h)"
    for entry in "${metrics[@]}"; do
        local metric="${entry%%:*}"
        local stat="${entry##*:}"
        local value
        value=$(aws cloudwatch get-metric-statistics             --namespace AWS/RDS             --metric-name "$metric"             --dimensions Name=DBInstanceIdentifier,Value="$db_id"             --start-time "$start_time"             --end-time "$end_time"             --period 3600             --statistics "$stat"             --query 'Datapoints | sort_by(@,&Timestamp) | [-1].'"$stat"             --output text 2>/dev/null)

        bdev-item "$metric" "${value:-N/A}"
    done
}

aws-rds-ls() {
    aws rds describe-db-instances         --query 'DBInstances[*].[DBInstanceIdentifier,Engine,DBInstanceClass,DBInstanceStatus,AllocatedStorage,MultiAZ]'         --output table
}

aws-lambda-ls() {
    aws lambda list-functions         --query 'Functions[*].[FunctionName,Runtime,MemorySize,LastModified,CodeSize]'         --output table
}

aws-lambda-invoke() {
    local func="${1:?Uso: aws-lambda-invoke <function-name> [payload-json]}"
    local payload="${2:-{\}}"

    aws lambda invoke         --function-name "$func"         --payload "$payload"         --cli-binary-format raw-in-base64-out         /tmp/lambda-response.json >/dev/null &&     bdev-ok "Respuesta de ${func}:" &&     cat /tmp/lambda-response.json && echo
}

aws-lambda-deploy() {
    local func="${1:?Uso: aws-lambda-deploy <function-name> <ruta-zip>}"
    local zip_file="${2:?Falta la ruta del archivo ZIP}"

    if [ ! -f "$zip_file" ]; then
        bdev-err "No existe el archivo: $zip_file"
        return 1
    fi

    bdev-info "Desplegando ${zip_file} en ${func}..."
    aws lambda update-function-code         --function-name "$func"         --zip-file "fileb://${zip_file}"         --publish         --query 'FunctionArn'         --output text
}

aws-lambda-metrics() {
    local func="${1:?Uso: aws-lambda-metrics <function-name> [horas]}"
    local hours="${2:-24}"
    local end_time start_time

    end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    start_time=$(date -u -d "${hours} hours ago" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null ||                  date -u -d "@$(($(date +%s) - hours * 3600))" +"%Y-%m-%dT%H:%M:%SZ")

    bdev-info "Métricas de Lambda: ${func}"
    for metric in Invocations Errors Duration; do
        local value
        value=$(aws cloudwatch get-metric-statistics             --namespace AWS/Lambda             --metric-name "$metric"             --dimensions Name=FunctionName,Value="$func"             --start-time "$start_time"             --end-time "$end_time"             --period 3600             --statistics Sum             --query 'Datapoints | sort_by(@,&Timestamp) | [-1].Sum'             --output text 2>/dev/null)

        bdev-item "$metric" "${value:-N/A}"
    done
}

aws-cw-alarms() {
    local state_filter="${1:-}"
    if [ -n "$state_filter" ]; then
        aws cloudwatch describe-alarms --state-value "$state_filter"             --query "MetricAlarms[?StateValue=='${state_filter}'].[AlarmName,StateValue,MetricName,Namespace]" --output table
    else
        aws cloudwatch describe-alarms             --query 'MetricAlarms[*].[AlarmName,StateValue,MetricName,Namespace]' --output table
    fi
}

aws-cw-alarm-history() {
    local alarm="${1:?Uso: aws-cw-alarm-history <alarm-name>}"
    aws cloudwatch describe-alarm-history         --alarm-name "$alarm"         --history-item-type StateUpdate         --max-records 20         --query 'AlarmHistoryItems[*].[Timestamp,HistorySummary]'         --output table
}

aws-cw-log-groups() {
    local prefix="${1:-}"
    if [ -n "$prefix" ]; then
        aws logs describe-log-groups --log-group-name-prefix "$prefix"             --query 'logGroups[*].[logGroupName,storedBytes,retentionInDays]' --output table
    else
        aws logs describe-log-groups             --query 'logGroups[*].[logGroupName,storedBytes,retentionInDays]' --output table
    fi
}

aws-cw-streams() {
    local group="${1:?Uso: aws-cw-streams <log-group-name> [límite]}"
    local limit="${2:-10}"
    aws logs describe-log-streams         --log-group-name "$group"         --order-by LastEventTime         --descending         --max-items "$limit"         --query 'logStreams[*].[logStreamName,lastEventTimestamp,lastIngestionTime]'         --output table
}

aws-ec2-ssm-stats() {
    local id="${1:?Uso: aws-ec2-ssm-stats <instance-id>}"
    local cmd_id status tries=0

    bdev-info "Enviando consulta SSM a ${id}..."
    cmd_id=$(aws ssm send-command         --instance-ids "$id"         --document-name "AWS-RunShellScript"         --parameters 'commands=["echo === RAM ===; free -m; echo === DISCO ===; df -h /"]'         --query 'Command.CommandId' --output text) || return 1

    status="Pending"
    while [[ "$status" == "Pending" || "$status" == "InProgress" || "$status" == "Delayed" ]] && [ "$tries" -lt 10 ]; do
        sleep 2
        status=$(aws ssm get-command-invocation             --command-id "$cmd_id"             --instance-id "$id"             --query 'Status' --output text 2>/dev/null || echo "Pending")
        tries=$((tries + 1))
    done

    if [ "$status" = "Success" ]; then
        aws ssm get-command-invocation             --command-id "$cmd_id"             --instance-id "$id"             --query 'StandardOutputContent' --output text
    else
        bdev-err "SSM no pudo ejecutar el comando (estado: ${status})."
        aws ssm get-command-invocation             --command-id "$cmd_id"             --instance-id "$id"             --query 'StandardErrorContent' --output text 2>/dev/null
        return 1
    fi
}

_fmt_pct() {
    local v="$1"
    case "$v" in
        ""|"None"|"null"|"N/A") printf "N/A" ;;
        *) LC_ALL=C printf "%.1f" "$v" 2>/dev/null || printf "N/A" ;;
    esac
}

_cw_last_avg() {
    local ns="$1" metric="$2" start="$3" end="$4" period="$5"
    shift 5
    local out
    out=$(aws cloudwatch get-metric-statistics         --namespace "$ns"         --metric-name "$metric"         --start-time "$start"         --end-time "$end"         --period "$period"         --statistics Average         "$@"         --query 'sort_by(Datapoints,&Timestamp)[-1].Average'         --output text 2>/dev/null)
    case "$out" in
        ""|"None"|"null") echo "N/A" ;;
        *) echo "$out" ;;
    esac
}

aws-ec2-list-native() {
    local filter_state="" filter_tag=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --running) filter_state="Name=instance-state-name,Values=running"; shift ;;
            --tag)     filter_tag="Name=tag:$2"; shift 2 ;;
            *) bdev-warn "Uso: aws-ec2-list-native [--running] [--tag clave=valor]"; return 1 ;;
        esac
    done

    local filters=()
    [ -n "$filter_state" ] && filters+=("$filter_state")
    [ -n "$filter_tag" ]   && filters+=("$filter_tag")

    local cmd=(aws ec2 describe-instances
        --query 'Reservations[].Instances[].[InstanceId,State.Name,PrivateIpAddress,PublicIpAddress,InstanceType]'
        --output text)
    [ ${#filters[@]} -gt 0 ] && cmd+=(--filters "${filters[@]}")

    local instances
    instances=$("${cmd[@]}") || return 1

    local end_time start_time
    end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    start_time=$(date -u -d '10 minutes ago' +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null ||                  date -u -d "@$(($(date +%s) - 600))" +"%Y-%m-%dT%H:%M:%SZ")

    printf "${_BDEV_CYAN}%-20s %-9s %-15s %-15s %-12s %-6s %-9s %-7s${_BDEV_NC}\n"         "INSTANCE ID" "ESTADO" "IP PRIVADA" "IP PÚBLICA" "TIPO" "CPU%" "CRÉD.CPU" "HEALTH"

    local id state priv pub itype cpu credit health
    while IFS=$'\t' read -r id state priv pub itype; do
        [ -z "$id" ] && continue
        cpu=$(_cw_last_avg AWS/EC2 CPUUtilization "$start_time" "$end_time" 300 --dimensions "Name=InstanceId,Value=$id")
        credit=$(_cw_last_avg AWS/EC2 CPUCreditBalance "$start_time" "$end_time" 300 --dimensions "Name=InstanceId,Value=$id")
        health=$(_cw_last_avg AWS/EC2 StatusCheckFailed "$start_time" "$end_time" 300 --dimensions "Name=InstanceId,Value=$id")

        cpu=$(_fmt_pct "$cpu")
        [ "$credit" != "N/A" ] && credit=$(LC_ALL=C printf "%.0f" "$credit" 2>/dev/null || echo "N/A")
        if [ "$health" = "N/A" ]; then
            health="-"
        else
            health=$(LC_ALL=C printf "%.0f" "$health" 2>/dev/null)
            [ "$health" = "0" ] && health="OK" || health="FALLO"
        fi

        [ "$priv" = "None" ] && priv="-"
        [ "$pub"  = "None" ] && pub="-"

        printf "%-20s %-9s %-15s %-15s %-12s %-6s %-9s %-7s\n"             "$id" "$state" "$priv" "$pub" "$itype" "$cpu" "$credit" "$health"
    done <<< "$instances"
}

aws-ec2-list-full() {
    local filter_state="" filter_tag=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --running) filter_state="Name=instance-state-name,Values=running"; shift ;;
            --tag)     filter_tag="Name=tag:$2"; shift 2 ;;
            *) bdev-warn "Uso: aws-ec2-list-full [--running] [--tag clave=valor]"; return 1 ;;
        esac
    done

    local filters=()
    [ -n "$filter_state" ] && filters+=("$filter_state")
    [ -n "$filter_tag" ]   && filters+=("$filter_tag")

    local describe_cmd=(aws ec2 describe-instances
        --query 'Reservations[].Instances[].[InstanceId,State.Name,PrivateIpAddress,PublicIpAddress,InstanceType]'
        --output text)
    [ ${#filters[@]} -gt 0 ] && describe_cmd+=(--filters "${filters[@]}")

    local instances
    instances=$("${describe_cmd[@]}") || return 1
    if [ -z "$instances" ]; then
        bdev-warn "No se encontraron instancias con los filtros aplicados."
        return 0
    fi

    local end_time start_time
    end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    start_time=$(date -u -d '10 minutes ago' +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null ||                  date -u -d "@$(($(date +%s) - 600))" +"%Y-%m-%dT%H:%M:%SZ")

    printf "${_BDEV_CYAN}%-20s %-10s %-15s %-15s %-12s %-7s %-7s %-8s${_BDEV_NC}\n"         "INSTANCE ID" "ESTADO" "IP PRIVADA" "IP PÚBLICA" "TIPO" "CPU%" "RAM%" "DISCO%"

    local id state priv pub itype cpu ram disk
    while IFS=$'\t' read -r id state priv pub itype; do
        [ -z "$id" ] && continue
        cpu=$(_cw_last_avg AWS/EC2 CPUUtilization "$start_time" "$end_time" 300 --dimensions "Name=InstanceId,Value=$id")
        ram=$(_cw_last_avg CWAgent mem_used_percent "$start_time" "$end_time" 300 --dimensions "Name=InstanceId,Value=$id")
        disk=$(_cw_last_avg CWAgent disk_used_percent "$start_time" "$end_time" 300             --dimensions "Name=InstanceId,Value=$id" "Name=path,Value=/" "Name=device,Value=xvda1" "Name=fstype,Value=xfs")

        cpu=$(_fmt_pct "$cpu")
        ram=$(_fmt_pct "$ram")
        disk=$(_fmt_pct "$disk")

        [ "$priv" = "None" ] && priv="-"
        [ "$pub"  = "None" ] && pub="-"

        printf "%-20s %-10s %-15s %-15s %-12s %-7s %-7s %-8s\n"             "$id" "$state" "$priv" "$pub" "$itype" "$cpu" "$ram" "$disk"
    done <<< "$instances"
}

# Terraform
alias tf='terraform'
alias tfi='terraform init'
alias tfp='terraform plan'
alias tfa='terraform apply'
alias tfd='terraform destroy'
alias tff='terraform fmt -recursive'
alias tfv='terraform validate'
alias tfo='terraform output'
alias tfs='terraform state'

tfsum() {
    terraform plan -no-color 2>&1 | grep -E '(will|must) be|Plan:|No changes'
}

tfc() {
    rm -rf .terraform .terraform.lock.hcl
    terraform init -upgrade
    bdev-ok "Terraform limpiado e inicializado de nuevo."
}

if command -v terraform >/dev/null 2>&1; then
    complete -C "$(command -v terraform)" tf
    complete -C "$(command -v terraform)" tfi
    complete -C "$(command -v terraform)" tfp
    complete -C "$(command -v terraform)" tfa
    complete -C "$(command -v terraform)" tfd
fi
