#!/usr/bin/env bash
# Galaxy Toolkit – Device detection module
# Reads device info via ADB and displays a summary.

# Device info variables (populated by device_detect)
DEVICE_MODEL=""
DEVICE_NAME=""
DEVICE_ANDROID=""
DEVICE_ONEUI=""
DEVICE_BATTERY=""
DEVICE_STORAGE=""
DEVICE_RAM=""

# Detect and display device information.
# Returns 0 on success, 1 if device is not reachable.
device_detect() {
    log_info "Detecting device..."

    DEVICE_MODEL="$(adb_getprop ro.product.model)"
    [[ -z "$DEVICE_MODEL" ]] && { print_fail "Could not read device model"; return 1; }

    DEVICE_NAME="$(adb_getprop ro.product.brand) $(adb_getprop ro.product.marketname)"
    DEVICE_NAME="${DEVICE_NAME:-$DEVICE_MODEL}"

    DEVICE_ANDROID="$(adb_getprop ro.build.version.release)"
    DEVICE_ONEUI="$(adb_getprop ro.build.version.oneui 2>/dev/null)"

    # Format One UI version (60100 -> 6.1)
    if [[ -n "$DEVICE_ONEUI" && "$DEVICE_ONEUI" =~ ^[0-9]+$ ]]; then
        local major=$((DEVICE_ONEUI / 10000))
        local minor=$(( (DEVICE_ONEUI % 10000) / 100 ))
        DEVICE_ONEUI="${major}.${minor}"
    fi

    DEVICE_BATTERY="$(adb_shell dumpsys battery 2>/dev/null | grep 'level:' | awk '{print $2}')%"

    # Total storage in GB
    local storage_kb
    storage_kb="$(adb_shell df /data 2>/dev/null | tail -1 | awk '{print $2}')"
    if [[ -n "$storage_kb" && "$storage_kb" =~ ^[0-9]+$ ]]; then
        DEVICE_STORAGE="$((storage_kb / 1024 / 1024))GB"
    else
        DEVICE_STORAGE="N/A"
    fi

    # Total RAM
    local ram_kb
    ram_kb="$(adb_shell cat /proc/meminfo 2>/dev/null | grep MemTotal | awk '{print $2}')"
    if [[ -n "$ram_kb" && "$ram_kb" =~ ^[0-9]+$ ]]; then
        DEVICE_RAM="$((ram_kb / 1024 / 1024))GB"
    else
        DEVICE_RAM="N/A"
    fi

    print_ok "${DEVICE_NAME} detected"
    echo
    print_kv "Model" "$DEVICE_MODEL"
    print_kv "Android" "$DEVICE_ANDROID"
    print_kv "One UI" "${DEVICE_ONEUI:-N/A}"
    print_kv "Battery" "$DEVICE_BATTERY"
    print_kv "Storage" "$DEVICE_STORAGE"
    print_kv "RAM" "$DEVICE_RAM"

    log_info "Model: ${DEVICE_MODEL}"
    log_info "Android: ${DEVICE_ANDROID}"
    log_info "One UI: ${DEVICE_ONEUI:-N/A}"

    return 0
}
