#!/usr/bin/env bash
# Galaxy Toolkit – Debloat module
# Safely removes bloatware via `pm uninstall -k --user 0` (keeps data, reversible).

# ─── Debloat state ────────────────────────────────────────────
DEBLOAT_REMOVED=0
DEBLOAT_FAILED=0
DEBLOAT_SKIPPED=0

# ─── Safety: estimate impact ─────────────────────────────────

# Estimate RAM/storage savings for a list of packages.
# This is a rough heuristic based on typical app sizes.
_estimate_savings() {
    local count="$1"
    # Average bloatware: ~12 MB RAM, ~17 MB storage
    local est_ram=$((count * 12))
    local est_storage=$((count * 17))
    echo "${est_ram}|${est_storage}"
}

# ─── Core debloat ─────────────────────────────────────────────

# Remove a single package (user-level uninstall, keeps data).
# Usage: _debloat_package <package_name>
# Returns 0 on success, 1 on failure.
_debloat_package() {
    local pkg="$1"

    log_info "Removing: ${pkg}"

    local result
    result="$(adb_shell pm uninstall -k --user 0 "$pkg" 2>&1)"

    if echo "$result" | grep -qi "success"; then
        log_info "Removed: ${pkg}"
        print_ok "${pkg}"
        return 0
    else
        log_error "Failed to remove: ${pkg} — ${result}"
        print_fail "${pkg} (${result})"
        return 1
    fi
}

# ─── Public API ───────────────────────────────────────────────

# Run the debloat process.
# Requires analyze_full to have been run first (uses ANALYZE_BLOAT_PACKAGES).
debloat_run() {
    echo

    # Ensure analysis was done
    if [[ ${#ANALYZE_BLOAT_PACKAGES[@]} -eq 0 ]]; then
        log_info "No analysis data, running analysis first..."
        analyze_full
    fi

    if [[ ${#ANALYZE_BLOAT_PACKAGES[@]} -eq 0 ]]; then
        print_ok "No bloatware to remove"
        return 0
    fi

    local count=${#ANALYZE_BLOAT_PACKAGES[@]}
    local savings
    savings="$(_estimate_savings "$count")"
    local est_ram="${savings%%|*}"
    local est_storage="${savings##*|}"

    # Show what will be removed
    echo -e "  ${CLR_BOLD}Debloat Summary${CLR_RESET}\n"
    print_kv "Packages" "${count} removable"
    print_kv "Est. RAM" "~${est_ram} MB"
    print_kv "Est. Storage" "~${est_storage} MB"
    echo
    echo -e "  ${CLR_GRAY}Method: pm uninstall -k --user 0 (reversible, keeps data)${CLR_RESET}"
    echo

    # List packages
    echo -e "  ${CLR_BOLD}Packages to remove:${CLR_RESET}\n"
    for pkg in "${ANALYZE_BLOAT_PACKAGES[@]}"; do
        echo -e "    ${CLR_GRAY}•${CLR_RESET} ${pkg}"
    done

    # Confirm
    echo
    echo -ne "  ${CLR_YELLOW}Continue? [y/N]:${CLR_RESET} "
    read -r confirm

    if [[ "$(echo "$confirm" | tr "[:upper:]" "[:lower:]")" != "y" ]]; then
        log_info "Debloat cancelled by user"
        print_warn "Debloat cancelled"
        return 0
    fi

    # Backup before debloat
    echo
    echo -e "  ${CLR_CYAN}Creating safety backup before debloat...${CLR_RESET}"
    backup_full

    # Remove packages
    echo
    echo -e "  ${CLR_BOLD}Removing packages...${CLR_RESET}\n"

    DEBLOAT_REMOVED=0
    DEBLOAT_FAILED=0
    DEBLOAT_SKIPPED=0

    for pkg in "${ANALYZE_BLOAT_PACKAGES[@]}"; do
        if _debloat_package "$pkg"; then
            DEBLOAT_REMOVED=$((DEBLOAT_REMOVED + 1))
        else
            DEBLOAT_FAILED=$((DEBLOAT_FAILED + 1))
        fi
    done

    # Summary
    echo
    echo -e "  ${CLR_BOLD}═══ Debloat Results ═══${CLR_RESET}\n"
    print_kv "Removed" "${DEBLOAT_REMOVED}"
    print_kv "Failed" "${DEBLOAT_FAILED}"
    print_kv "Total" "${count}"

    if [[ $DEBLOAT_REMOVED -gt 0 ]]; then
        echo
        print_ok "Debloat complete. Reboot recommended."
        echo -ne "\n  ${CLR_YELLOW}Reboot device now? [y/N]:${CLR_RESET} "
        read -r reboot_confirm

        if [[ "$(echo "$reboot_confirm" | tr "[:upper:]" "[:lower:]")" == "y" ]]; then
            log_info "Rebooting device..."
            adb_shell reboot
            print_ok "Rebooting..."
        fi
    fi

    log_info "Debloat done: ${DEBLOAT_REMOVED} removed, ${DEBLOAT_FAILED} failed"
    return 0
}

# Interactive mode: let user pick which packages to remove.
debloat_interactive() {
    echo

    # Ensure analysis was done
    if [[ ${#ANALYZE_BLOAT_PACKAGES[@]} -eq 0 ]]; then
        analyze_full
    fi

    if [[ ${#ANALYZE_BLOAT_PACKAGES[@]} -eq 0 ]]; then
        print_ok "No bloatware to remove"
        return 0
    fi

    echo -e "\n  ${CLR_BOLD}Select packages to remove:${CLR_RESET}\n"

    local i=1
    for pkg in "${ANALYZE_BLOAT_PACKAGES[@]}"; do
        echo -e "  ${CLR_WHITE}[${i}]${CLR_RESET} ${pkg}"
        i=$((i + 1))
    done
    echo -e "  ${CLR_WHITE}[A]${CLR_RESET} All"
    echo -e "  ${CLR_WHITE}[0]${CLR_RESET} Cancel"

    echo
    echo -ne "  Select (comma-separated, e.g. 1,3,5): "
    read -r selection

    [[ "$selection" == "0" ]] && return 0

    local -a selected_packages=()

    if [[ "$(echo "$selection" | tr "[:upper:]" "[:lower:]")" == "a" ]]; then
        selected_packages=("${ANALYZE_BLOAT_PACKAGES[@]}")
    else
        IFS=',' read -ra indices <<< "$selection"
        for idx in "${indices[@]}"; do
            idx="$(echo "$idx" | tr -d '[:space:]')"
            if [[ "$idx" =~ ^[0-9]+$ ]] && [[ $idx -ge 1 ]] && [[ $idx -le ${#ANALYZE_BLOAT_PACKAGES[@]} ]]; then
                selected_packages+=("${ANALYZE_BLOAT_PACKAGES[$((idx - 1))]}")
            else
                print_warn "Invalid index: ${idx}"
            fi
        done
    fi

    if [[ ${#selected_packages[@]} -eq 0 ]]; then
        print_warn "No valid packages selected"
        return 0
    fi

    echo
    echo -e "  ${CLR_BOLD}Will remove ${#selected_packages[@]} package(s)${CLR_RESET}"
    echo -ne "  ${CLR_YELLOW}Continue? [y/N]:${CLR_RESET} "
    read -r confirm

    if [[ "$(echo "$confirm" | tr "[:upper:]" "[:lower:]")" != "y" ]]; then
        print_warn "Cancelled"
        return 0
    fi

    # Backup
    backup_full

    echo
    echo -e "  ${CLR_BOLD}Removing...${CLR_RESET}\n"

    DEBLOAT_REMOVED=0
    DEBLOAT_FAILED=0

    for pkg in "${selected_packages[@]}"; do
        if _debloat_package "$pkg"; then
            DEBLOAT_REMOVED=$((DEBLOAT_REMOVED + 1))
        else
            DEBLOAT_FAILED=$((DEBLOAT_FAILED + 1))
        fi
    done

    echo
    print_kv "Removed" "${DEBLOAT_REMOVED}"
    print_kv "Failed" "${DEBLOAT_FAILED}"

    log_info "Interactive debloat: ${DEBLOAT_REMOVED} removed, ${DEBLOAT_FAILED} failed"
    return 0
}
