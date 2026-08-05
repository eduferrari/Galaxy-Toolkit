#!/usr/bin/env bash
# Galaxy Toolkit – Logger module
# Provides structured logging to file and stdout.

_log_file=""

# Initialize logging for today's date.
logger_init() {
    local log_dir="${PROJECT_ROOT}/${DIR_LOGS}"
    mkdir -p "$log_dir"

    _log_file="${log_dir}/$(date '+%Y-%m-%d').log"
    touch "$_log_file"
}

# Write a log entry.
# Usage: log <LEVEL> <message>
# Levels: INFO, WARN, ERROR, DEBUG
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp
    timestamp="$(date '+%H:%M:%S')"
    local entry="[${timestamp}][${level}] ${message}"

    # Always write to file
    if [[ -n "$_log_file" ]]; then
        echo "$entry" >> "$_log_file"
    fi

    # Print to stdout with color
    case "$level" in
        INFO)  echo -e "${CLR_GREEN}${entry}${CLR_RESET}" ;;
        WARN)  echo -e "${CLR_YELLOW}${entry}${CLR_RESET}" ;;
        ERROR) echo -e "${CLR_RED}${entry}${CLR_RESET}" ;;
        DEBUG) [[ "${DEBUG:-0}" == "1" ]] && echo -e "${CLR_GRAY}${entry}${CLR_RESET}" ;;
    esac
}

# Convenience wrappers
log_info()  { log "INFO"  "$@"; }
log_warn()  { log "WARN"  "$@"; }
log_error() { log "ERROR" "$@"; }
log_debug() { log "DEBUG" "$@"; }
