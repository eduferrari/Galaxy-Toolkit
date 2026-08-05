#!/usr/bin/env bash
# Galaxy Toolkit – ADB module
# Handles ADB detection and command execution.

ADB_BIN=""

# Find the adb binary.
# Returns 0 if found, 1 otherwise.
adb_detect() {
    log_info "Checking adb..."

    # Check common locations
    local candidates=("adb" "$HOME/Android/Sdk/platform-tools/adb" "/usr/local/bin/adb")

    for candidate in "${candidates[@]}"; do
        if command -v "$candidate" &>/dev/null; then
            ADB_BIN="$candidate"
            log_info "ADB found at: ${ADB_BIN}"
            print_ok "adb found ($(${ADB_BIN} version 2>/dev/null | head -1))"
            return 0
        fi
    done

    log_error "ADB not found"
    print_fail "adb not found"
    echo
    echo "  Install Android SDK Platform Tools or add adb to your PATH."
    echo "  https://developer.android.com/tools/releases/platform-tools"
    return 1
}

# Check if a device is connected and authorized.
# Returns 0 if a device is ready, 1 otherwise.
adb_check_device() {
    local devices
    devices="$("$ADB_BIN" devices 2>/dev/null | grep -w 'device$')"

    if [[ -z "$devices" ]]; then
        local unauthorized
        unauthorized="$("$ADB_BIN" devices 2>/dev/null | grep -w 'unauthorized')"

        if [[ -n "$unauthorized" ]]; then
            log_warn "Device connected but unauthorized"
            print_warn "Device unauthorized – check the USB debugging prompt on your device"
        else
            log_error "No device connected"
            print_fail "No device connected"
            echo
            echo "  1. Enable Developer Options on your device"
            echo "  2. Enable USB Debugging"
            echo "  3. Connect via USB and accept the prompt"
        fi
        return 1
    fi

    local device_count
    device_count="$(echo "$devices" | wc -l)"

    if [[ "$device_count" -gt 1 ]]; then
        log_warn "Multiple devices detected (${device_count})"
        print_warn "Multiple devices detected – using the first one"
    fi

    log_info "Device connected and authorized"
    return 0
}

# Run an adb shell command.
# Usage: adb_shell <command>
adb_shell() {
    "$ADB_BIN" shell "$@" 2>/dev/null
}

# Get a system property.
# Usage: adb_getprop <property>
adb_getprop() {
    adb_shell getprop "$1" | tr -d '\r'
}
