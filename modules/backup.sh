#!/usr/bin/env bash
# Galaxy Toolkit – Backup module
# Creates backups of installed packages and device state before any changes.

# ─── Backup directory for current session ─────────────────────
BACKUP_DIR=""
BACKUP_TIMESTAMP=""

# ─── Initialize backup directory ─────────────────────────────

# Create a timestamped backup folder.
# Usage: backup_init
backup_init() {
    BACKUP_TIMESTAMP="$(date '+%Y%m%d_%H%M%S')"
    BACKUP_DIR="${PROJECT_ROOT}/${DIR_BACKUPS}/${DEVICE_MODEL}_${BACKUP_TIMESTAMP}"

    mkdir -p "$BACKUP_DIR"
    log_info "Backup directory: ${BACKUP_DIR}"
    return 0
}

# ─── Backup functions ────────────────────────────────────────

# Save the full list of installed packages (user + system).
backup_packages() {
    local output="${BACKUP_DIR}/packages.txt"

    log_info "Backing up package list..."
    print_kv "Packages" "saving..."

    adb_shell pm list packages -f 2>/dev/null | sed 's/^package://' | sort > "$output"

    local count
    count="$(wc -l < "$output")"
    log_info "Saved ${count} packages to packages.txt"
    print_ok "${count} packages saved"

    return 0
}

# Save only disabled/uninstalled packages (for restore reference).
backup_disabled_packages() {
    local output="${BACKUP_DIR}/packages-disabled.txt"

    log_info "Backing up disabled packages..."

    adb_shell pm list packages -d 2>/dev/null | sed 's/^package://' | sort > "$output"

    local count
    count="$(wc -l < "$output")"
    log_info "Saved ${count} disabled packages"

    return 0
}

# Save current device settings (system, secure, global).
backup_settings() {
    local dir="${BACKUP_DIR}/settings"
    mkdir -p "$dir"

    log_info "Backing up device settings..."
    print_kv "Settings" "saving..."

    adb_shell settings list system  2>/dev/null > "${dir}/system.txt"
    adb_shell settings list secure  2>/dev/null > "${dir}/secure.txt"
    adb_shell settings list global  2>/dev/null > "${dir}/global.txt"

    log_info "Device settings saved"
    print_ok "Device settings saved"

    return 0
}

# Save device properties snapshot.
backup_device_info() {
    local output="${BACKUP_DIR}/device-info.txt"

    log_info "Backing up device info..."

    {
        echo "# Galaxy Toolkit – Device Snapshot"
        echo "# Generated: $(date '+%Y-%m-%d %H:%M:%S')"
        echo ""
        echo "model=${DEVICE_MODEL}"
        echo "brand=${DEVICE_BRAND}"
        echo "market_name=${DEVICE_MARKET_NAME}"
        echo "android=${DEVICE_ANDROID}"
        echo "sdk=${DEVICE_SDK}"
        echo "oneui=${DEVICE_ONEUI}"
        echo "security_patch=${DEVICE_SECURITY_PATCH}"
        echo "build=${DEVICE_BUILD_NUMBER}"
        echo "serial=${DEVICE_SERIAL}"
        echo "battery_level=${DEVICE_BATTERY_LEVEL}"
        echo "storage_total=${DEVICE_STORAGE_TOTAL}"
        echo "storage_free=${DEVICE_STORAGE_FREE}"
        echo "ram_total=${DEVICE_RAM_TOTAL}"
        echo "cpu_abi=${DEVICE_CPU_ABI}"
        echo "screen=${DEVICE_SCREEN_RESOLUTION}"
    } > "$output"

    log_info "Device info snapshot saved"
    return 0
}

# Save battery stats.
backup_battery() {
    local output="${BACKUP_DIR}/battery-stats.txt"

    log_info "Backing up battery stats..."

    adb_shell dumpsys battery 2>/dev/null > "$output"

    log_info "Battery stats saved"
    return 0
}

# ─── Full backup ──────────────────────────────────────────────

# Run all backup steps.
# Returns 0 on success.
backup_full() {
    echo
    log_info "Starting full backup..."

    backup_init

    echo -e "\n  ${CLR_BOLD}Creating backup: ${DEVICE_MODEL}_${BACKUP_TIMESTAMP}${CLR_RESET}\n"

    backup_device_info
    backup_packages
    backup_disabled_packages
    backup_settings
    backup_battery

    echo
    print_ok "Backup complete: ${BACKUP_DIR}"
    log_info "Full backup completed: ${BACKUP_DIR}"

    # Show backup contents
    echo
    echo -e "  ${CLR_BOLD}Backup contents:${CLR_RESET}"
    local size
    size="$(du -sh "$BACKUP_DIR" 2>/dev/null | awk '{print $1}')"
    print_kv "Location" "$BACKUP_DIR"
    print_kv "Size" "$size"
    echo
    ls -1 "$BACKUP_DIR" | while read -r item; do
        echo "    ${item}"
    done

    return 0
}

# ─── List existing backups ────────────────────────────────────

backup_list() {
    local backup_root="${PROJECT_ROOT}/${DIR_BACKUPS}"

    echo
    echo -e "  ${CLR_BOLD}Available backups:${CLR_RESET}"
    echo

    local count=0
    if [[ -d "$backup_root" ]]; then
        for dir in "$backup_root"/*/; do
            [[ -d "$dir" ]] || continue
            local name
            name="$(basename "$dir")"
            [[ "$name" == ".gitkeep" ]] && continue
            local size
            size="$(du -sh "$dir" 2>/dev/null | awk '{print $1}')"
            count=$((count + 1))
            echo -e "  ${CLR_WHITE}[${count}]${CLR_RESET} ${name} (${size})"
        done
    fi

    if [[ $count -eq 0 ]]; then
        print_warn "No backups found"
    else
        echo
        echo "  ${count} backup(s) found"
    fi
}
