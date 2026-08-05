#!/usr/bin/env bash
# Galaxy Toolkit – Device detection module
# Reads comprehensive device info via ADB and displays a summary.

# ─── Device info variables (populated by device_detect) ─────
DEVICE_MODEL=""
DEVICE_BRAND=""
DEVICE_MARKET_NAME=""
DEVICE_DISPLAY_NAME=""
DEVICE_ANDROID=""
DEVICE_SDK=""
DEVICE_ONEUI=""
DEVICE_SECURITY_PATCH=""
DEVICE_BUILD_NUMBER=""
DEVICE_SERIAL=""
DEVICE_BATTERY_LEVEL=""
DEVICE_BATTERY_HEALTH=""
DEVICE_BATTERY_TEMP=""
DEVICE_STORAGE_TOTAL=""
DEVICE_STORAGE_USED=""
DEVICE_STORAGE_FREE=""
DEVICE_RAM_TOTAL=""
DEVICE_RAM_AVAILABLE=""
DEVICE_CPU_ABI=""
DEVICE_SCREEN_DENSITY=""
DEVICE_SCREEN_RESOLUTION=""
DEVICE_WIFI_MAC=""
DEVICE_PACKAGES_CONF=""
DEVICE_IS_SAMSUNG=false

# ─── Internal helpers ────────────────────────────────────────

# Safely read a property, return empty string on failure.
_safe_getprop() {
    local val
    val="$(adb_getprop "$1" 2>/dev/null)"
    val="${val//[$'\r\n']/}"  # strip carriage returns
    echo "$val"
}

# Safely read dumpsys field.
# Usage: _dumpsys_field <service> <field_grep>
_dumpsys_field() {
    adb_shell dumpsys "$1" 2>/dev/null | grep -i "$2" | head -1 | awk -F': ' '{print $2}' | tr -d '[:space:]'
}

# Format bytes to human-readable.
# Usage: _format_size_kb <kilobytes>
_format_size_kb() {
    local kb="$1"
    if [[ -z "$kb" || ! "$kb" =~ ^[0-9]+$ ]]; then
        echo "N/A"
        return
    fi
    local gb=$((kb / 1024 / 1024))
    local mb=$(( (kb / 1024) % 1024 ))
    if [[ $gb -gt 0 ]]; then
        if [[ $mb -gt 512 ]]; then
            echo "$((gb + 1)) GB"
        else
            echo "${gb} GB"
        fi
    else
        echo "$((kb / 1024)) MB"
    fi
}

# ─── Detection functions ─────────────────────────────────────

_detect_identity() {
    DEVICE_BRAND="$(_safe_getprop ro.product.brand)"
    DEVICE_MODEL="$(_safe_getprop ro.product.model)"
    DEVICE_MARKET_NAME="$(_safe_getprop ro.product.marketname)"
    DEVICE_SERIAL="$(_safe_getprop ro.serialno)"

    [[ -z "$DEVICE_MODEL" ]] && { print_fail "Could not read device model"; return 1; }

    # Build display name
    if [[ -n "$DEVICE_MARKET_NAME" ]]; then
        DEVICE_DISPLAY_NAME="${DEVICE_BRAND} ${DEVICE_MARKET_NAME}"
    else
        DEVICE_DISPLAY_NAME="${DEVICE_BRAND} ${DEVICE_MODEL}"
    fi

    # Check if Samsung
    local brand_lower
    brand_lower="$(echo "$DEVICE_BRAND" | tr "[:upper:]" "[:lower:]")"
    if [[ "$brand_lower" == "samsung" ]]; then
        DEVICE_IS_SAMSUNG=true
    else
        DEVICE_IS_SAMSUNG=false
        log_warn "Device brand is '${DEVICE_BRAND}', not Samsung. Some features may not work."
    fi

    return 0
}

_detect_software() {
    DEVICE_ANDROID="$(_safe_getprop ro.build.version.release)"
    DEVICE_SDK="$(_safe_getprop ro.build.version.sdk)"
    DEVICE_SECURITY_PATCH="$(_safe_getprop ro.build.version.security_patch)"
    DEVICE_BUILD_NUMBER="$(_safe_getprop ro.build.display.id)"

    # One UI version (Samsung stores as integer, e.g. 60100 = 6.1.0)
    local oneui_raw
    oneui_raw="$(_safe_getprop ro.build.version.oneui)"
    if [[ -n "$oneui_raw" && "$oneui_raw" =~ ^[0-9]+$ ]]; then
        local major=$((oneui_raw / 10000))
        local minor=$(( (oneui_raw % 10000) / 100 ))
        local patch=$((oneui_raw % 100))
        if [[ $patch -gt 0 ]]; then
            DEVICE_ONEUI="${major}.${minor}.${patch}"
        else
            DEVICE_ONEUI="${major}.${minor}"
        fi
    else
        DEVICE_ONEUI="$oneui_raw"
    fi
}

_detect_battery() {
    local battery_dump
    battery_dump="$(adb_shell dumpsys battery 2>/dev/null)"

    DEVICE_BATTERY_LEVEL="$(echo "$battery_dump" | grep 'level:' | awk '{print $2}' | tr -d '[:space:]')"
    DEVICE_BATTERY_HEALTH="$(echo "$battery_dump" | grep 'health:' | awk '{print $2}' | tr -d '[:space:]')"
    DEVICE_BATTERY_TEMP="$(echo "$battery_dump" | grep 'temperature:' | awk '{print $2}' | tr -d '[:space:]')"

    # Health code to text
    case "$DEVICE_BATTERY_HEALTH" in
        2) DEVICE_BATTERY_HEALTH="Good" ;;
        3) DEVICE_BATTERY_HEALTH="Overheat" ;;
        4) DEVICE_BATTERY_HEALTH="Dead" ;;
        5) DEVICE_BATTERY_HEALTH="Over voltage" ;;
        6) DEVICE_BATTERY_HEALTH="Failure" ;;
        7) DEVICE_BATTERY_HEALTH="Cold" ;;
        *) DEVICE_BATTERY_HEALTH="${DEVICE_BATTERY_HEALTH:-N/A}" ;;
    esac

    # Temperature is in tenths of degrees
    if [[ -n "$DEVICE_BATTERY_TEMP" && "$DEVICE_BATTERY_TEMP" =~ ^[0-9]+$ ]]; then
        local whole=$((DEVICE_BATTERY_TEMP / 10))
        local frac=$((DEVICE_BATTERY_TEMP % 10))
        DEVICE_BATTERY_TEMP="${whole}.${frac}°C"
    else
        DEVICE_BATTERY_TEMP="N/A"
    fi
}

_detect_storage() {
    local df_output
    df_output="$(adb_shell df /data 2>/dev/null | tail -1)"

    local total_kb used_kb free_kb
    total_kb="$(echo "$df_output" | awk '{print $2}')"
    used_kb="$(echo "$df_output" | awk '{print $3}')"
    free_kb="$(echo "$df_output" | awk '{print $4}')"

    DEVICE_STORAGE_TOTAL="$(_format_size_kb "$total_kb")"
    DEVICE_STORAGE_USED="$(_format_size_kb "$used_kb")"
    DEVICE_STORAGE_FREE="$(_format_size_kb "$free_kb")"
}

_detect_memory() {
    local meminfo
    meminfo="$(adb_shell cat /proc/meminfo 2>/dev/null)"

    local total_kb avail_kb
    total_kb="$(echo "$meminfo" | grep '^MemTotal:' | awk '{print $2}')"
    avail_kb="$(echo "$meminfo" | grep '^MemAvailable:' | awk '{print $2}')"

    DEVICE_RAM_TOTAL="$(_format_size_kb "$total_kb")"
    DEVICE_RAM_AVAILABLE="$(_format_size_kb "$avail_kb")"
}

_detect_hardware() {
    DEVICE_CPU_ABI="$(_safe_getprop ro.product.cpu.abi)"
    DEVICE_SCREEN_DENSITY="$(_safe_getprop ro.sf.lcd_density)"

    local wm_size
    wm_size="$(adb_shell wm size 2>/dev/null | grep 'Physical size:' | awk '{print $3}' | tr -d '[:space:]')"
    DEVICE_SCREEN_RESOLUTION="${wm_size:-N/A}"
}

# Find model-specific package config file.
_detect_packages_conf() {
    local model_lower
    model_lower="$(echo "$DEVICE_MODEL" | tr "[:upper:]" "[:lower:]")"  # e.g. sm-x205
    local conf_file="${PROJECT_ROOT}/${DIR_CONFIG}/packages-${model_lower}.conf"

    if [[ -f "$conf_file" ]]; then
        DEVICE_PACKAGES_CONF="$conf_file"
        log_info "Found model-specific config: packages-${model_lower}.conf"
    else
        DEVICE_PACKAGES_CONF=""
        log_info "No model-specific config found for ${DEVICE_MODEL}, will use common packages only"
    fi
}

# ─── Public API ───────────────────────────────────────────────

# Full device detection — populates all DEVICE_* variables.
# Returns 0 on success, 1 if device is not reachable.
device_detect() {
    log_info "Detecting device..."

    _detect_identity || return 1
    _detect_software
    _detect_battery
    _detect_storage
    _detect_memory
    _detect_hardware
    _detect_packages_conf

    log_info "Model: ${DEVICE_MODEL}"
    log_info "Android: ${DEVICE_ANDROID} (SDK ${DEVICE_SDK})"
    log_info "One UI: ${DEVICE_ONEUI:-N/A}"
    log_info "Battery: ${DEVICE_BATTERY_LEVEL}%"
    log_info "Storage: ${DEVICE_STORAGE_TOTAL} (${DEVICE_STORAGE_FREE} free)"
    log_info "RAM: ${DEVICE_RAM_TOTAL} (${DEVICE_RAM_AVAILABLE} available)"

    return 0
}

# Display device summary to stdout.
device_print_summary() {
    print_ok "${DEVICE_DISPLAY_NAME} detected"
    echo

    echo -e "  ${CLR_BOLD}Identity${CLR_RESET}"
    print_kv "Model" "$DEVICE_MODEL"
    print_kv "Brand" "$DEVICE_BRAND"
    print_kv "Name" "${DEVICE_MARKET_NAME:-N/A}"
    print_kv "Serial" "${DEVICE_SERIAL:-N/A}"
    echo

    echo -e "  ${CLR_BOLD}Software${CLR_RESET}"
    print_kv "Android" "${DEVICE_ANDROID} (SDK ${DEVICE_SDK})"
    print_kv "One UI" "${DEVICE_ONEUI:-N/A}"
    print_kv "Security" "${DEVICE_SECURITY_PATCH:-N/A}"
    print_kv "Build" "${DEVICE_BUILD_NUMBER:-N/A}"
    echo

    echo -e "  ${CLR_BOLD}Battery${CLR_RESET}"
    print_kv "Level" "${DEVICE_BATTERY_LEVEL:-N/A}%"
    print_kv "Health" "$DEVICE_BATTERY_HEALTH"
    print_kv "Temperature" "$DEVICE_BATTERY_TEMP"
    echo

    echo -e "  ${CLR_BOLD}Storage${CLR_RESET}"
    print_kv "Total" "$DEVICE_STORAGE_TOTAL"
    print_kv "Used" "$DEVICE_STORAGE_USED"
    print_kv "Free" "$DEVICE_STORAGE_FREE"
    echo

    echo -e "  ${CLR_BOLD}Hardware${CLR_RESET}"
    print_kv "RAM Total" "$DEVICE_RAM_TOTAL"
    print_kv "RAM Free" "$DEVICE_RAM_AVAILABLE"
    print_kv "CPU ABI" "${DEVICE_CPU_ABI:-N/A}"
    print_kv "Screen" "${DEVICE_SCREEN_RESOLUTION} (${DEVICE_SCREEN_DENSITY}dpi)"

    if [[ "$DEVICE_IS_SAMSUNG" == false ]]; then
        echo
        print_warn "This is not a Samsung device. Some features may not work as expected."
    fi

    if [[ -n "$DEVICE_PACKAGES_CONF" ]]; then
        echo
        print_ok "Model-specific package list found"
    fi
}

# Quick one-line summary for the startup flow.
device_print_short() {
    print_ok "${DEVICE_DISPLAY_NAME} detected"
    print_kv "Model" "$DEVICE_MODEL"
    print_kv "Android" "$DEVICE_ANDROID"
    print_kv "One UI" "${DEVICE_ONEUI:-N/A}"
    print_kv "Battery" "${DEVICE_BATTERY_LEVEL:-N/A}%"
    print_kv "Storage" "$DEVICE_STORAGE_TOTAL"
    print_kv "RAM" "$DEVICE_RAM_TOTAL"
}
