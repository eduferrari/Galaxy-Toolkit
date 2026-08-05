#!/usr/bin/env bash
# Galaxy Toolkit – Analyze module
# Scans the device for performance issues, bloatware, and optimization opportunities.

# ─── Analysis results ────────────────────────────────────────
ANALYZE_BLOAT_COUNT=0
ANALYZE_BLOAT_PACKAGES=()
ANALYZE_DISABLED_COUNT=0
ANALYZE_RUNNING_SERVICES=0
ANALYZE_RAM_USAGE_PCT=0
ANALYZE_STORAGE_USAGE_PCT=0
ANALYZE_BATTERY_DRAIN=()
ANALYZE_SCORE=0

# ─── Helpers ─────────────────────────────────────────────────

# Load packages from a config file, skipping comments and blanks.
# Usage: _load_packages <file>
# Outputs one package per line.
_load_packages() {
    local file="$1"
    [[ -f "$file" ]] || return
    grep -v '^\s*#' "$file" | grep -v '^\s*$' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | while read -r pkg; do
        [[ -n "$pkg" ]] && echo "$pkg"
    done
}

# Check if a package is installed on the device.
# Usage: _is_installed <package>
_is_installed() {
    adb_shell pm list packages 2>/dev/null | grep -qF "package:$1"
}

# ─── Analysis steps ──────────────────────────────────────────

# Scan for removable bloatware.
_analyze_bloatware() {
    log_info "Analyzing bloatware..."
    echo -e "\n  ${CLR_BOLD}Bloatware Analysis${CLR_RESET}\n"

    ANALYZE_BLOAT_PACKAGES=()
    ANALYZE_BLOAT_COUNT=0

    # Load common packages
    local common_conf="${PROJECT_ROOT}/${DIR_CONFIG}/packages-common.conf"
    local model_conf="${DEVICE_PACKAGES_CONF}"

    local -a target_packages=()

    while IFS= read -r pkg; do
        target_packages+=("$pkg")
    done < <(_load_packages "$common_conf")

    if [[ -n "$model_conf" ]]; then
        while IFS= read -r pkg; do
            target_packages+=("$pkg")
        done < <(_load_packages "$model_conf")
    fi

    # Remove duplicates
    local -a unique_packages=()
    if [[ ${#target_packages[@]} -gt 0 ]]; then
        while IFS= read -r pkg; do
            [[ -n "$pkg" ]] && unique_packages+=("$pkg")
        done < <(printf '%s\n' "${target_packages[@]}" | sort -u)
    fi

    if [[ ${#unique_packages[@]} -eq 0 ]]; then
        print_ok "No bloatware packages configured"
        return
    fi

    # Check which are installed
    local installed_packages
    installed_packages="$(adb_shell pm list packages 2>/dev/null)"

    for pkg in "${unique_packages[@]}"; do
        if echo "$installed_packages" | grep -qF "package:${pkg}"; then
            ANALYZE_BLOAT_PACKAGES+=("$pkg")
            ANALYZE_BLOAT_COUNT=$((ANALYZE_BLOAT_COUNT + 1))
        fi
    done

    if [[ $ANALYZE_BLOAT_COUNT -gt 0 ]]; then
        print_warn "Found ${ANALYZE_BLOAT_COUNT} removable packages:"
        echo
        for pkg in "${ANALYZE_BLOAT_PACKAGES[@]}"; do
            echo -e "    ${CLR_GRAY}•${CLR_RESET} ${pkg}"
        done
    else
        print_ok "No bloatware detected"
    fi

    # Count already disabled
    ANALYZE_DISABLED_COUNT="$(adb_shell pm list packages -d 2>/dev/null | wc -l)"
    log_info "Bloatware: ${ANALYZE_BLOAT_COUNT} removable, ${ANALYZE_DISABLED_COUNT} already disabled"
}

# Analyze memory usage.
_analyze_memory() {
    log_info "Analyzing memory..."
    echo -e "\n  ${CLR_BOLD}Memory Analysis${CLR_RESET}\n"

    local meminfo
    meminfo="$(adb_shell cat /proc/meminfo 2>/dev/null)"

    local total_kb avail_kb
    total_kb="$(echo "$meminfo" | grep '^MemTotal:' | awk '{print $2}')"
    avail_kb="$(echo "$meminfo" | grep '^MemAvailable:' | awk '{print $2}')"

    if [[ -n "$total_kb" && -n "$avail_kb" && "$total_kb" -gt 0 ]]; then
        local used_kb=$((total_kb - avail_kb))
        ANALYZE_RAM_USAGE_PCT=$((used_kb * 100 / total_kb))

        print_kv "Total" "$(_format_size_kb "$total_kb")"
        print_kv "Available" "$(_format_size_kb "$avail_kb")"
        print_kv "Usage" "${ANALYZE_RAM_USAGE_PCT}%"

        if [[ $ANALYZE_RAM_USAGE_PCT -gt 85 ]]; then
            print_warn "High memory pressure (>${ANALYZE_RAM_USAGE_PCT}%)"
        elif [[ $ANALYZE_RAM_USAGE_PCT -gt 70 ]]; then
            print_warn "Moderate memory usage"
        else
            print_ok "Memory usage is healthy"
        fi
    else
        print_fail "Could not read memory info"
    fi
}

# Analyze storage usage.
_analyze_storage() {
    log_info "Analyzing storage..."
    echo -e "\n  ${CLR_BOLD}Storage Analysis${CLR_RESET}\n"

    local df_output
    df_output="$(adb_shell df /data 2>/dev/null | tail -1)"

    local total_kb used_kb
    total_kb="$(echo "$df_output" | awk '{print $2}')"
    used_kb="$(echo "$df_output" | awk '{print $3}')"

    if [[ -n "$total_kb" && -n "$used_kb" && "$total_kb" -gt 0 ]]; then
        ANALYZE_STORAGE_USAGE_PCT=$((used_kb * 100 / total_kb))

        print_kv "Total" "$(_format_size_kb "$total_kb")"
        print_kv "Used" "$(_format_size_kb "$used_kb") (${ANALYZE_STORAGE_USAGE_PCT}%)"
        print_kv "Free" "$DEVICE_STORAGE_FREE"

        if [[ $ANALYZE_STORAGE_USAGE_PCT -gt 90 ]]; then
            print_warn "Storage critically low!"
        elif [[ $ANALYZE_STORAGE_USAGE_PCT -gt 75 ]]; then
            print_warn "Storage getting full"
        else
            print_ok "Storage is healthy"
        fi
    else
        print_fail "Could not read storage info"
    fi
}

# Count running services.
_analyze_services() {
    log_info "Analyzing running services..."
    echo -e "\n  ${CLR_BOLD}Running Services${CLR_RESET}\n"

    ANALYZE_RUNNING_SERVICES="$(adb_shell dumpsys activity services 2>/dev/null | grep -c 'ServiceRecord{' || echo 0)"

    print_kv "Running" "${ANALYZE_RUNNING_SERVICES} services"

    if [[ $ANALYZE_RUNNING_SERVICES -gt 150 ]]; then
        print_warn "High number of services — optimization recommended"
    elif [[ $ANALYZE_RUNNING_SERVICES -gt 100 ]]; then
        print_warn "Moderate number of services"
    else
        print_ok "Service count is reasonable"
    fi
}

# Identify top battery consumers.
_analyze_battery() {
    log_info "Analyzing battery consumers..."
    echo -e "\n  ${CLR_BOLD}Battery Consumers${CLR_RESET}\n"

    print_kv "Level" "${DEVICE_BATTERY_LEVEL:-N/A}%"
    print_kv "Health" "${DEVICE_BATTERY_HEALTH}"
    print_kv "Temp" "${DEVICE_BATTERY_TEMP}"
}

# ─── Health score ─────────────────────────────────────────────

# Calculate an overall health score (0-100).
_calculate_score() {
    ANALYZE_SCORE=100

    # Penalize for bloatware (up to -25)
    if [[ $ANALYZE_BLOAT_COUNT -gt 20 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 25))
    elif [[ $ANALYZE_BLOAT_COUNT -gt 10 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 15))
    elif [[ $ANALYZE_BLOAT_COUNT -gt 0 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 5))
    fi

    # Penalize for RAM usage (up to -25)
    if [[ $ANALYZE_RAM_USAGE_PCT -gt 85 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 25))
    elif [[ $ANALYZE_RAM_USAGE_PCT -gt 70 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 10))
    fi

    # Penalize for storage (up to -25)
    if [[ $ANALYZE_STORAGE_USAGE_PCT -gt 90 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 25))
    elif [[ $ANALYZE_STORAGE_USAGE_PCT -gt 75 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 10))
    fi

    # Penalize for services (up to -25)
    if [[ $ANALYZE_RUNNING_SERVICES -gt 150 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 25))
    elif [[ $ANALYZE_RUNNING_SERVICES -gt 100 ]]; then
        ANALYZE_SCORE=$((ANALYZE_SCORE - 10))
    fi

    [[ $ANALYZE_SCORE -lt 0 ]] && ANALYZE_SCORE=0
}

# ─── Public API ───────────────────────────────────────────────

# Run full analysis.
analyze_full() {
    echo
    log_info "Starting device analysis..."
    echo -e "  ${CLR_BOLD}Analyzing ${DEVICE_DISPLAY_NAME}...${CLR_RESET}"

    _analyze_bloatware
    _analyze_memory
    _analyze_storage
    _analyze_services
    _analyze_battery
    _calculate_score

    # Summary
    echo -e "\n  ${CLR_BOLD}═══ Health Score ═══${CLR_RESET}\n"

    local score_color="$CLR_GREEN"
    if [[ $ANALYZE_SCORE -lt 50 ]]; then
        score_color="$CLR_RED"
    elif [[ $ANALYZE_SCORE -lt 75 ]]; then
        score_color="$CLR_YELLOW"
    fi

    echo -e "  ${score_color}${CLR_BOLD}${ANALYZE_SCORE}/100${CLR_RESET}"
    echo

    if [[ $ANALYZE_BLOAT_COUNT -gt 0 ]]; then
        echo -e "  ${CLR_CYAN}Tip:${CLR_RESET} Run ${CLR_WHITE}[4] Debloat${CLR_RESET} to remove ${ANALYZE_BLOAT_COUNT} unnecessary packages"
    fi

    log_info "Analysis complete. Score: ${ANALYZE_SCORE}/100"
    return 0
}
