#!/usr/bin/env bash
# Galaxy Toolkit – Restore module
# Restores previously uninstalled packages from backup.

# ─── Public API ───────────────────────────────────────────────

# List backups and let user pick one to restore packages from.
restore_packages() {
    local backup_root="${PROJECT_ROOT}/${DIR_BACKUPS}"

    echo
    echo -e "  ${CLR_BOLD}Restore Packages${CLR_RESET}\n"

    # Collect backup dirs
    local -a backup_dirs=()
    if [[ -d "$backup_root" ]]; then
        for dir in "$backup_root"/*/; do
            [[ -d "$dir" && -f "${dir}packages.txt" ]] && backup_dirs+=("$dir")
        done
    fi

    if [[ ${#backup_dirs[@]} -eq 0 ]]; then
        print_warn "No backups with package data found"
        return 0
    fi

    # Show backups
    local i=1
    for dir in "${backup_dirs[@]}"; do
        local name
        name="$(basename "$dir")"
        local count
        count="$(wc -l < "${dir}packages.txt")"
        echo -e "  ${CLR_WHITE}[${i}]${CLR_RESET} ${name} (${count} packages)"
        i=$((i + 1))
    done
    echo -e "  ${CLR_WHITE}[0]${CLR_RESET} Cancel"
    echo
    echo -ne "  Select backup: "
    read -r choice

    [[ "$choice" == "0" ]] && return 0

    if ! [[ "$choice" =~ ^[0-9]+$ ]] || [[ $choice -lt 1 ]] || [[ $choice -gt ${#backup_dirs[@]} ]]; then
        print_warn "Invalid selection"
        return 1
    fi

    local selected_dir="${backup_dirs[$((choice - 1))]}"
    local packages_file="${selected_dir}packages.txt"

    # Get currently installed packages
    local current_packages
    current_packages="$(adb_shell pm list packages 2>/dev/null)"

    # Find packages that were in backup but are not installed now
    local -a missing=()
    while IFS= read -r line; do
        # packages.txt format: /path/to/apk=com.package.name
        local pkg="${line##*=}"
        pkg="${pkg//[$'\r\n']/}"
        [[ -z "$pkg" ]] && continue
        if ! echo "$current_packages" | grep -qF "package:${pkg}"; then
            missing+=("$pkg")
        fi
    done < "$packages_file"

    if [[ ${#missing[@]} -eq 0 ]]; then
        print_ok "All packages from backup are currently installed"
        return 0
    fi

    echo
    echo -e "  ${CLR_BOLD}${#missing[@]} packages to restore:${CLR_RESET}\n"
    for pkg in "${missing[@]}"; do
        echo -e "    ${CLR_GRAY}•${CLR_RESET} ${pkg}"
    done

    echo
    echo -ne "  ${CLR_YELLOW}Restore all? [y/N]:${CLR_RESET} "
    read -r confirm
    [[ "$(echo "$confirm" | tr "[:upper:]" "[:lower:]")" != "y" ]] && { print_warn "Cancelled"; return 0; }

    echo
    local restored=0 failed=0
    for pkg in "${missing[@]}"; do
        log_info "Restoring: ${pkg}"
        local result
        result="$(adb_shell cmd package install-existing "$pkg" 2>&1)"

        if echo "$result" | grep -qi "installed"; then
            print_ok "${pkg}"
            restored=$((restored + 1))
        else
            print_fail "${pkg}"
            failed=$((failed + 1))
        fi
    done

    echo
    print_kv "Restored" "$restored"
    print_kv "Failed" "$failed"
    log_info "Restore done: ${restored} restored, ${failed} failed"

    if [[ $restored -gt 0 ]]; then
        echo
        echo -ne "  ${CLR_YELLOW}Reboot device? [y/N]:${CLR_RESET} "
        read -r reboot_confirm
        [[ "$(echo "$reboot_confirm" | tr "[:upper:]" "[:lower:]")" == "y" ]] && adb_shell reboot && print_ok "Rebooting..."
    fi

    return 0
}
