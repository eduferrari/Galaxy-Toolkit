#!/usr/bin/env bash
# Galaxy Toolkit – Optimize module
# Applies safe performance and battery optimizations via ADB settings.

# ─── Optimization state ──────────────────────────────────────
OPTIMIZE_APPLIED=0
OPTIMIZE_SKIPPED=0

# ─── Individual optimizations ────────────────────────────────

# Disable window/transition/animator animations (makes UI feel snappier).
_optimize_animations() {
    log_info "Optimizing: animations"
    echo -e "  ${CLR_BOLD}Animations${CLR_RESET}"

    local changed=0
    for setting in window_animation_scale transition_animation_scale animator_duration_scale; do
        local current
        current="$(adb_shell settings get global "$setting" 2>/dev/null | tr -d '[:space:]')"

        if [[ "$current" == "0.5" ]]; then
            print_ok "${setting} already optimized (0.5)"
            OPTIMIZE_SKIPPED=$((OPTIMIZE_SKIPPED + 1))
        else
            adb_shell settings put global "$setting" 0.5 2>/dev/null
            print_ok "${setting}: ${current:-1.0} → 0.5"
            changed=$((changed + 1))
        fi
    done

    OPTIMIZE_APPLIED=$((OPTIMIZE_APPLIED + changed))
    log_info "Animations: ${changed} changed"
}

# Limit background processes.
_optimize_background_limit() {
    log_info "Optimizing: background process limit"
    echo -e "\n  ${CLR_BOLD}Background Processes${CLR_RESET}"

    local current
    current="$(adb_shell settings get global background_process_limit 2>/dev/null | tr -d '[:space:]')"

    # -1 or empty = standard limit; we set to 4 (keeps last 4 apps)
    if [[ "$current" == "4" ]]; then
        print_ok "Already limited to 4 processes"
        OPTIMIZE_SKIPPED=$((OPTIMIZE_SKIPPED + 1))
    else
        adb_shell settings put global background_process_limit 4 2>/dev/null
        print_ok "Limit: ${current:--1 (default)} → 4"
        OPTIMIZE_APPLIED=$((OPTIMIZE_APPLIED + 1))
    fi

    log_info "Background limit: ${current:--1} → 4"
}

# Disable always-on display (saves battery).
_optimize_aod() {
    log_info "Optimizing: Always-on Display"
    echo -e "\n  ${CLR_BOLD}Always-on Display${CLR_RESET}"

    local current
    current="$(adb_shell settings get secure aod_mode 2>/dev/null | tr -d '[:space:]')"

    if [[ "$current" == "0" ]]; then
        print_ok "AOD already disabled"
        OPTIMIZE_SKIPPED=$((OPTIMIZE_SKIPPED + 1))
    else
        adb_shell settings put secure aod_mode 0 2>/dev/null
        print_ok "AOD disabled"
        OPTIMIZE_APPLIED=$((OPTIMIZE_APPLIED + 1))
    fi
}

# Reduce screen timeout for battery saving.
_optimize_screen_timeout() {
    log_info "Optimizing: screen timeout"
    echo -e "\n  ${CLR_BOLD}Screen Timeout${CLR_RESET}"

    local current
    current="$(adb_shell settings get system screen_off_timeout 2>/dev/null | tr -d '[:space:]')"

    # 30000 ms = 30 seconds
    local target=30000
    if [[ "$current" -le "$target" ]] 2>/dev/null; then
        print_ok "Already ${current}ms (≤30s)"
        OPTIMIZE_SKIPPED=$((OPTIMIZE_SKIPPED + 1))
    else
        adb_shell settings put system screen_off_timeout "$target" 2>/dev/null
        local current_sec=$(( ${current:-60000} / 1000 ))
        print_ok "Timeout: ${current_sec}s → 30s"
        OPTIMIZE_APPLIED=$((OPTIMIZE_APPLIED + 1))
    fi
}

# Clear cached/orphaned data.
_optimize_cache() {
    log_info "Optimizing: clearing cache"
    echo -e "\n  ${CLR_BOLD}Cache${CLR_RESET}"

    # Trim cache partitions
    adb_shell pm trim-caches 512M 2>/dev/null
    print_ok "Trimmed system cache"
    OPTIMIZE_APPLIED=$((OPTIMIZE_APPLIED + 1))
}

# Disable usage data collection.
_optimize_telemetry() {
    log_info "Optimizing: telemetry/usage data"
    echo -e "\n  ${CLR_BOLD}Telemetry${CLR_RESET}"

    local changed=0

    # Disable usage stats access (Samsung)
    local send_diag
    send_diag="$(adb_shell settings get secure send_action_app_error 2>/dev/null | tr -d '[:space:]')"
    if [[ "$send_diag" != "0" ]]; then
        adb_shell settings put secure send_action_app_error 0 2>/dev/null
        print_ok "Disabled error reporting"
        changed=$((changed + 1))
    else
        print_ok "Error reporting already disabled"
    fi

    OPTIMIZE_APPLIED=$((OPTIMIZE_APPLIED + changed))
    OPTIMIZE_SKIPPED=$((OPTIMIZE_SKIPPED + (1 - changed)))
}

# ─── Public API ───────────────────────────────────────────────

# Run all optimizations.
optimize_full() {
    echo
    log_info "Starting optimizations..."
    echo -e "  ${CLR_BOLD}Optimizing ${DEVICE_DISPLAY_NAME}${CLR_RESET}\n"

    echo -e "  ${CLR_GRAY}These changes are safe and reversible via Settings or Restore.${CLR_RESET}\n"

    echo -ne "  ${CLR_YELLOW}Apply all optimizations? [y/N]:${CLR_RESET} "
    read -r confirm
    if [[ "$(echo "$confirm" | tr "[:upper:]" "[:lower:]")" != "y" ]]; then
        print_warn "Cancelled"
        return 0
    fi

    # Backup settings first
    echo
    echo -e "  ${CLR_CYAN}Backing up current settings...${CLR_RESET}"
    backup_init
    backup_settings
    echo

    OPTIMIZE_APPLIED=0
    OPTIMIZE_SKIPPED=0

    _optimize_animations
    _optimize_background_limit
    _optimize_aod
    _optimize_screen_timeout
    _optimize_cache
    _optimize_telemetry

    # Summary
    echo
    echo -e "  ${CLR_BOLD}═══ Optimization Results ═══${CLR_RESET}\n"
    print_kv "Applied" "$OPTIMIZE_APPLIED"
    print_kv "Skipped" "${OPTIMIZE_SKIPPED} (already optimized)"
    echo
    print_ok "Optimization complete"

    log_info "Optimization done: ${OPTIMIZE_APPLIED} applied, ${OPTIMIZE_SKIPPED} skipped"
    return 0
}

# Interactive: let user pick optimizations.
optimize_interactive() {
    echo
    echo -e "  ${CLR_BOLD}Select optimizations:${CLR_RESET}\n"
    echo -e "  ${CLR_WHITE}[1]${CLR_RESET} Reduce animations (snappier UI)"
    echo -e "  ${CLR_WHITE}[2]${CLR_RESET} Limit background processes (save RAM)"
    echo -e "  ${CLR_WHITE}[3]${CLR_RESET} Disable Always-on Display (save battery)"
    echo -e "  ${CLR_WHITE}[4]${CLR_RESET} Reduce screen timeout (save battery)"
    echo -e "  ${CLR_WHITE}[5]${CLR_RESET} Clear system cache"
    echo -e "  ${CLR_WHITE}[6]${CLR_RESET} Disable telemetry"
    echo -e "  ${CLR_WHITE}[A]${CLR_RESET} All"
    echo -e "  ${CLR_WHITE}[0]${CLR_RESET} Cancel"
    echo
    echo -ne "  Select (comma-separated): "
    read -r selection

    [[ "$selection" == "0" ]] && return 0

    # Backup first
    backup_init
    backup_settings

    OPTIMIZE_APPLIED=0
    OPTIMIZE_SKIPPED=0

    if [[ "$(echo "$selection" | tr "[:upper:]" "[:lower:]")" == "a" ]]; then
        _optimize_animations
        _optimize_background_limit
        _optimize_aod
        _optimize_screen_timeout
        _optimize_cache
        _optimize_telemetry
    else
        IFS=',' read -ra choices <<< "$selection"
        for c in "${choices[@]}"; do
            c="$(echo "$c" | tr -d '[:space:]')"
            case "$c" in
                1) _optimize_animations ;;
                2) _optimize_background_limit ;;
                3) _optimize_aod ;;
                4) _optimize_screen_timeout ;;
                5) _optimize_cache ;;
                6) _optimize_telemetry ;;
                *) print_warn "Invalid: ${c}" ;;
            esac
        done
    fi

    echo
    print_kv "Applied" "$OPTIMIZE_APPLIED"
    print_kv "Skipped" "$OPTIMIZE_SKIPPED"
    return 0
}
