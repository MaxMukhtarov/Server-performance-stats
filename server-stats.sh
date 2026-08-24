#!/usr/bin/env bash

set -o pipefail

VERSION="2.0.0"

# ============================================================
# Default thresholds
# ============================================================

CPU_WARNING=80
CPU_CRITICAL=90

MEMORY_WARNING=80
MEMORY_CRITICAL=90

DISK_WARNING=80
DISK_CRITICAL=90

# ============================================================
# Output flags
# ============================================================

JSON_OUTPUT=false

SHOW_ALL=false
SHOW_CPU=false
SHOW_MEMORY=false
SHOW_DISK=false
SHOW_PROCESSES=false
SHOW_SYSTEM=false
SHOW_USERS=false
SHOW_SECURITY=false
SHOW_SERVICES=false

EXIT_STATUS=0

# ============================================================
# Colors
# ============================================================

if [[ -t 1 ]]; then
    RED='\033[0;31m'
    YELLOW='\033[1;33m'
    GREEN='\033[0;32m'
    RESET='\033[0m'
else
    RED=''
    YELLOW=''
    GREEN=''
    RESET=''
fi

# ============================================================
# Utility
# ============================================================

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

update_exit_status() {
    local new_status="$1"

    if (( new_status > EXIT_STATUS )); then
        EXIT_STATUS="$new_status"
    fi
}

get_status() {
    local value="$1"
    local warning="$2"
    local critical="$3"

    if awk "BEGIN {exit !($value >= $critical)}"; then
        echo "CRITICAL"
    elif awk "BEGIN {exit !($value >= $warning)}"; then
        echo "WARNING"
    else
        echo "OK"
    fi
}

status_code() {
    case "$1" in
        OK)
            echo 0
            ;;
        WARNING)
            echo 1
            ;;
        CRITICAL)
            echo 2
            ;;
        *)
            echo 3
            ;;
    esac
}

status_color() {
    case "$1" in
        OK)
            echo -e "${GREEN}OK${RESET}"
            ;;
        WARNING)
            echo -e "${YELLOW}WARNING${RESET}"
            ;;
        CRITICAL)
            echo -e "${RED}CRITICAL${RESET}"
            ;;
        *)
            echo "$1"
            ;;
    esac
}

print_section() {
    echo
    echo "========================================"
    echo " $1"
    echo "========================================"
}

# ============================================================
# CPU
# ============================================================

get_cpu_usage() {
    local cpu1 cpu2
    local user1 nice1 system1 idle1 iowait1 irq1 softirq1 steal1
    local user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2
    local total1 total2
    local idle_total1 idle_total2
    local total_diff idle_diff

    cpu1=$(awk '/^cpu / {
        print $2,$3,$4,$5,$6,$7,$8,$9
        exit
    }' /proc/stat)

    sleep 1

    cpu2=$(awk '/^cpu / {
        print $2,$3,$4,$5,$6,$7,$8,$9
        exit
    }' /proc/stat)

    read -r user1 nice1 system1 idle1 iowait1 irq1 softirq1 steal1 <<< "$cpu1"
    read -r user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 <<< "$cpu2"

    total1=$((user1 + nice1 + system1 + idle1 + iowait1 + irq1 + softirq1 + steal1))
    total2=$((user2 + nice2 + system2 + idle2 + iowait2 + irq2 + softirq2 + steal2))

    idle_total1=$((idle1 + iowait1))
    idle_total2=$((idle2 + iowait2))

    total_diff=$((total2 - total1))
    idle_diff=$((idle_total2 - idle_total1))

    if (( total_diff <= 0 )); then
        echo "0.00"
        return
    fi

    awk -v total="$total_diff" -v idle="$idle_diff" \
        'BEGIN {printf "%.2f", (1 - idle / total) * 100}'
}

show_cpu() {
    local cpu status code

    cpu=$(get_cpu_usage)
    status=$(get_status "$cpu" "$CPU_WARNING" "$CPU_CRITICAL")
    code=$(status_code "$status")

    update_exit_status "$code"

    print_section "CPU"

    printf "%-20s : %s%%\n" "Usage" "$cpu"
    printf "%-20s : %b\n" "Status" "$(status_color "$status")"
    printf "%-20s : %s\n" "Cores" "$(get_cpu_cores)"
    printf "%-20s : %s\n" "Load Average" "$(get_load_average)"
}

# ============================================================
# MEMORY
# ============================================================

get_memory_info() {
    awk '
    /^MemTotal:/ {
        total=$2
    }

    /^MemAvailable:/ {
        available=$2
    }

    END {
        used=total-available

        printf "%.0f %.0f %.0f %.2f\n",
            total,
            used,
            available,
            (used/total)*100
    }
    ' /proc/meminfo
}

show_memory() {
    local memory
    local total used available percentage
    local status code

    memory=$(get_memory_info)

    read -r total used available percentage <<< "$memory"

    status=$(get_status "$percentage" "$MEMORY_WARNING" "$MEMORY_CRITICAL")
    code=$(status_code "$status")

    update_exit_status "$code"

    local total_gb
    local used_gb
    local available_gb

    total_gb=$(awk -v value="$total" 'BEGIN {printf "%.2f", value/1024/1024}')
    used_gb=$(awk -v value="$used" 'BEGIN {printf "%.2f", value/1024/1024}')
    available_gb=$(awk -v value="$available" 'BEGIN {printf "%.2f", value/1024/1024}')

    print_section "MEMORY"

    printf "%-20s : %.2f GB\n" "Total" "$total_gb"
    printf "%-20s : %.2f GB\n" "Used" "$used_gb"
    printf "%-20s : %.2f GB\n" "Available" "$available_gb"
    printf "%-20s : %.2f%%\n" "Usage" "$percentage"
    printf "%-20s : %b\n" "Status" "$(status_color "$status")"
}

# ============================================================
# DISK
# ============================================================

get_disk_data() {
    df -P -x tmpfs -x devtmpfs 2>/dev/null |
        awk '
        NR > 1 {
            gsub("%", "", $5)

            printf "%s|%s|%s|%s|%s\n",
                $1,
                $2,
                $3,
                $4,
                $5
        }'
}

show_disk() {
    local disk_status=0

    print_section "DISK"

    printf "%-30s %10s %10s %10s %8s\n" \
        "Filesystem" "Used" "Free" "Total" "Usage"

    while IFS='|' read -r filesystem total used available percentage; do

        [[ -z "$filesystem" ]] && continue

        local status
        local code

        status=$(get_status "$percentage" "$DISK_WARNING" "$DISK_CRITICAL")
        code=$(status_code "$status")

        update_exit_status "$code"

        printf "%-30s %10s %10s %10s %7s%% %b\n" \
            "$filesystem" \
            "$used" \
            "$available" \
            "$total" \
            "$percentage" \
            "$(status_color "$status")"

    done < <(get_disk_data)
}

# ============================================================
# PROCESSES
# ============================================================

get_top_cpu_processes() {
    ps -eo pid,user,comm,%cpu,%mem --sort=-%cpu |
        head -n 6
}

get_top_memory_processes() {
    ps -eo pid,user,comm,%cpu,%mem --sort=-%mem |
        head -n 6
}

show_processes() {

    print_section "TOP 5 PROCESSES BY CPU"

    get_top_cpu_processes

    print_section "TOP 5 PROCESSES BY MEMORY"

    get_top_memory_processes
}

# ============================================================
# SYSTEM
# ============================================================

get_os() {
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release

        echo "${PRETTY_NAME:-Unknown}"
    else
        echo "Unknown"
    fi
}

get_hostname() {
    hostname 2>/dev/null || echo "Unknown"
}

get_kernel() {
    uname -r
}

get_uptime() {
    uptime -p 2>/dev/null || echo "Unknown"
}

get_load_average() {
    awk '{print $1, $2, $3}' /proc/loadavg
}

get_cpu_cores() {
    nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo
}

show_system() {

    print_section "SYSTEM"

    printf "%-20s : %s\n" "Hostname" "$(get_hostname)"
    printf "%-20s : %s\n" "OS" "$(get_os)"
    printf "%-20s : %s\n" "Kernel" "$(get_kernel)"
    printf "%-20s : %s\n" "Uptime" "$(get_uptime)"
    printf "%-20s : %s\n" "CPU Cores" "$(get_cpu_cores)"
    printf "%-20s : %s\n" "Load Average" "$(get_load_average)"
}

# ============================================================
# USERS
# ============================================================

get_logged_users() {
    who 2>/dev/null || true
}

show_users() {

    print_section "LOGGED-IN USERS"

    get_logged_users
}

# ============================================================
# SECURITY
# ============================================================

get_failed_logins() {

    if command_exists journalctl; then
        journalctl --no-pager 2>/dev/null |
            grep -Ei "failed password|authentication failure|invalid user" |
            wc -l

        return
    fi

    if [[ -f /var/log/auth.log ]]; then
        grep -Ei "failed password|authentication failure|invalid user" \
            /var/log/auth.log 2>/dev/null |
            wc -l

        return
    fi

    if [[ -f /var/log/secure ]]; then
        grep -Ei "failed password|authentication failure|invalid user" \
            /var/log/secure 2>/dev/null |
            wc -l

        return
    fi

    echo "0"
}

show_security() {

    print_section "SECURITY"

    printf "%-30s : %s\n" \
        "Failed login attempts" \
        "$(get_failed_logins)"
}

# ============================================================
# SERVICES
# ============================================================

get_failed_services() {
    if command_exists systemctl; then
        systemctl --failed --no-legend --plain 2>/dev/null
    else
        true
    fi
}

show_services() {

    print_section "FAILED SYSTEMD SERVICES"

    local failed

    failed=$(get_failed_services)

    if [[ -z "$failed" ]]; then
        echo "No failed services."
    else
        echo "$failed"
        update_exit_status 1
    fi
}

# ============================================================
# JSON
# ============================================================

json_escape() {
    local value="$1"

    value=${value//\\/\\\\}
    value=${value//\"/\\\"}

    printf '%s' "$value"
}

show_json() {

    local cpu
    local memory

    cpu=$(get_cpu_usage)
    memory=$(get_memory_info)

    local total used available percentage

    read -r total used available percentage <<< "$memory"

    local cpu_status
    local memory_status

    cpu_status=$(get_status "$cpu" "$CPU_WARNING" "$CPU_CRITICAL")
    memory_status=$(get_status "$percentage" "$MEMORY_WARNING" "$MEMORY_CRITICAL")

    local hostname_value
    local os_value
    local kernel_value
    local uptime_value
    local cores
    local load

    hostname_value=$(json_escape "$(get_hostname)")
    os_value=$(json_escape "$(get_os)")
    kernel_value=$(json_escape "$(get_kernel)")
    uptime_value=$(json_escape "$(get_uptime)")
    cores=$(get_cpu_cores)
    load=$(get_load_average)

    update_exit_status "$(status_code "$cpu_status")"
    update_exit_status "$(status_code "$memory_status")"

    printf '{\n'
    printf '  "version": "%s",\n' "$VERSION"

    printf '  "system": {\n'
    printf '    "hostname": "%s",\n' "$hostname_value"
    printf '    "os": "%s",\n' "$os_value"
    printf '    "kernel": "%s",\n' "$kernel_value"
    printf '    "uptime": "%s",\n' "$uptime_value"
    printf '    "cpu_cores": %s,\n' "$cores"
    printf '    "load_average": "%s"\n' "$load"
    printf '  },\n'

    printf '  "cpu": {\n'
    printf '    "usage_percent": %s,\n' "$cpu"
    printf '    "status": "%s"\n' "$cpu_status"
    printf '  },\n'

    printf '  "memory": {\n'
    printf '    "total_kb": %s,\n' "$total"
    printf '    "used_kb": %s,\n' "$used"
    printf '    "available_kb": %s,\n' "$available"
    printf '    "usage_percent": %s,\n' "$percentage"
    printf '    "status": "%s"\n' "$memory_status"
    printf '  },\n'

    printf '  "disk": [\n'

    local first=true

    while IFS='|' read -r filesystem total_disk used_disk available_disk percentage_disk; do

        [[ -z "$filesystem" ]] && continue

        local disk_status
        disk_status=$(get_status "$percentage_disk" "$DISK_WARNING" "$DISK_CRITICAL")

        update_exit_status "$(status_code "$disk_status")"

        if [[ "$first" == false ]]; then
            printf ',\n'
        fi

        first=false

        printf '    {\n'
        printf '      "filesystem": "%s",\n' "$(json_escape "$filesystem")"
        printf '      "total_kb": %s,\n' "$total_disk"
        printf '      "used_kb": %s,\n' "$used_disk"
        printf '      "available_kb": %s,\n' "$available_disk"
        printf '      "usage_percent": %s,\n' "$percentage_disk"
        printf '      "status": "%s"\n' "$disk_status"
        printf '    }'

    done < <(get_disk_data)

    printf '\n  ],\n'

    printf '  "processes": {\n'

    printf '    "top_cpu": [\n'

    local process_first=true

    while read -r pid user command cpu_value memory_value; do

        [[ "$pid" == "PID" ]] && continue
        [[ -z "$pid" ]] && continue

        if [[ "$process_first" == false ]]; then
            printf ',\n'
        fi

        process_first=false

        printf '      {\n'
        printf '        "pid": %s,\n' "$pid"
        printf '        "user": "%s",\n' "$(json_escape "$user")"
        printf '        "command": "%s",\n' "$(json_escape "$command")"
        printf '        "cpu_percent": %s,\n' "$cpu_value"
        printf '        "memory_percent": %s\n' "$memory_value"
        printf '      }'

    done < <(get_top_cpu_processes)

    printf '\n    ],\n'

    printf '    "top_memory": [\n'

    process_first=true

    while read -r pid user command cpu_value memory_value; do

        [[ "$pid" == "PID" ]] && continue
        [[ -z "$pid" ]] && continue

        if [[ "$process_first" == false ]]; then
            printf ',\n'
        fi

        process_first=false

        printf '      {\n'
        printf '        "pid": %s,\n' "$pid"
        printf '        "user": "%s",\n' "$(json_escape "$user")"
        printf '        "command": "%s",\n' "$(json_escape "$command")"
        printf '        "cpu_percent": %s,\n' "$cpu_value"
        printf '        "memory_percent": %s\n' "$memory_value"
        printf '      }'

    done < <(get_top_memory_processes)

    printf '\n    ]\n'
    printf '  },\n'

    printf '  "security": {\n'
    printf '    "failed_login_attempts": %s\n' "$(get_failed_logins)"
    printf '  }\n'

    printf '}\n'
}

# ============================================================
# Threshold configuration
# ============================================================

set_threshold() {

    local name="$1"
    local warning="$2"
    local critical="$3"

    if ! [[ "$warning" =~ ^[0-9]+([.][0-9]+)?$ ]] ||
       ! [[ "$critical" =~ ^[0-9]+([.][0-9]+)?$ ]]; then

        echo "Threshold values must be numbers." >&2
        exit 1
    fi

    if awk "BEGIN {exit !($warning >= $critical)}"; then
        echo "WARNING threshold must be lower than CRITICAL." >&2
        exit 1
    fi

    case "$name" in
        cpu)
            CPU_WARNING="$warning"
            CPU_CRITICAL="$critical"
            ;;
        memory)
            MEMORY_WARNING="$warning"
            MEMORY_CRITICAL="$critical"
            ;;
        disk)
            DISK_WARNING="$warning"
            DISK_CRITICAL="$critical"
            ;;
        *)
            echo "Unknown threshold: $name" >&2
            exit 1
            ;;
    esac
}

# ============================================================
# Help
# ============================================================

show_help() {

    cat <<EOF

Server Stats v$VERSION

Usage:
    $0 [OPTIONS]

Monitoring:
    --all
    --cpu
    --memory
    --disk
    --processes
    --system
    --users
    --security
    --services

Output:
    --json

Thresholds:
    --cpu-warning N
    --cpu-critical N

    --memory-warning N
    --memory-critical N

    --disk-warning N
    --disk-critical N

Other:
    --version
    --help

Examples:

    $0 --all

    $0 --cpu --memory --disk

    $0 --cpu --processes

    $0 --all --json

    $0 --all \
       --cpu-warning 70 \
       --cpu-critical 90

Exit codes:

    0 = OK
    1 = WARNING
    2 = CRITICAL

EOF
}

# ============================================================
# Argument parsing
# ============================================================

if [[ $# -eq 0 ]]; then
    SHOW_ALL=true
fi

while [[ $# -gt 0 ]]; do

    case "$1" in

        --all)
            SHOW_ALL=true
            ;;

        --cpu)
            SHOW_CPU=true
            ;;

        --memory)
            SHOW_MEMORY=true
            ;;

        --disk)
            SHOW_DISK=true
            ;;

        --processes)
            SHOW_PROCESSES=true
            ;;

        --system)
            SHOW_SYSTEM=true
            ;;

        --users)
            SHOW_USERS=true
            ;;

        --security)
            SHOW_SECURITY=true
            ;;

        --services)
            SHOW_SERVICES=true
            ;;

        --json)
            JSON_OUTPUT=true
            ;;

        --cpu-warning)
            set_threshold cpu "$2" "$CPU_CRITICAL"
            shift
            ;;

        --cpu-critical)
            set_threshold cpu "$CPU_WARNING" "$2"
            shift
            ;;

        --memory-warning)
            set_threshold memory "$2" "$MEMORY_CRITICAL"
            shift
            ;;

        --memory-critical)
            set_threshold memory "$MEMORY_WARNING" "$2"
            shift
            ;;

        --disk-warning)
            set_threshold disk "$2" "$DISK_CRITICAL"
            shift
            ;;

        --disk-critical)
            set_threshold disk "$DISK_WARNING" "$2"
            shift
            ;;

        --version)
            echo "Server Stats v$VERSION"
            exit 0
            ;;

        --help|-h)
            show_help
            exit 0
            ;;

        *)
            echo "Unknown option: $1" >&2
            echo "Use --help for usage." >&2
            exit 1
            ;;

    esac

    shift
done

# ============================================================
# Main
# ============================================================

if [[ "$JSON_OUTPUT" == true ]]; then

    show_json
    exit "$EXIT_STATUS"

fi

if [[ "$SHOW_ALL" == true ]]; then
    show_system
    show_cpu
    show_memory
    show_disk
    show_processes
    show_users
    show_security
    show_services
else
    [[ "$SHOW_SYSTEM" == true ]] && show_system
    [[ "$SHOW_CPU" == true ]] && show_cpu
    [[ "$SHOW_MEMORY" == true ]] && show_memory
    [[ "$SHOW_DISK" == true ]] && show_disk
    [[ "$SHOW_PROCESSES" == true ]] && show_processes
    [[ "$SHOW_USERS" == true ]] && show_users
    [[ "$SHOW_SECURITY" == true ]] && show_security
    [[ "$SHOW_SERVICES" == true ]] && show_services
fi

exit "$EXIT_STATUS"