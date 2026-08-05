#!/usr/bin/env bash
# ═══════════════════════════════════════════════
#  Samsung Galaxy Toolkit
#  https://github.com/eduferrari/Galaxy-Toolkit.git
# ═══════════════════════════════════════════════
#
# A modular tool for managing Samsung Galaxy devices via ADB.
# Debloat, optimize, backup, and generate reports.
#
# Usage: ./galaxy-toolkit.sh [--debug]

set -euo pipefail

# ─── Resolve project root ───────────────────────
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PROJECT_ROOT

# ─── Parse arguments ────────────────────────────
export DEBUG=0
for arg in "$@"; do
    case "$arg" in
        --debug) DEBUG=1 ;;
    esac
done

# ─── Load configuration ─────────────────────────
source "${PROJECT_ROOT}/config/colors.conf"
source "${PROJECT_ROOT}/config/settings.conf"

# ─── Load modules ───────────────────────────────
source "${PROJECT_ROOT}/modules/logger.sh"
source "${PROJECT_ROOT}/modules/utils.sh"
source "${PROJECT_ROOT}/modules/adb.sh"
source "${PROJECT_ROOT}/modules/device.sh"
source "${PROJECT_ROOT}/modules/analyze.sh"
source "${PROJECT_ROOT}/modules/debloat.sh"
source "${PROJECT_ROOT}/modules/optimize.sh"
source "${PROJECT_ROOT}/modules/backup.sh"
source "${PROJECT_ROOT}/modules/restore.sh"
source "${PROJECT_ROOT}/modules/report.sh"
source "${PROJECT_ROOT}/modules/menu.sh"

# ─── Main ────────────────────────────────────────
main() {
    logger_init
    log_info "Galaxy Toolkit started"

    print_banner

    # Step 1: Check ADB
    adb_detect || die "ADB is required. Aborting."

    echo

    # Step 2: Check device connection
    adb_check_device || die "No authorized device found. Aborting."

    echo

    # Step 3: Initial device detection
    device_detect || die "Could not detect device. Aborting."
    device_print_short

    echo
    echo -ne "  Press Enter to continue to the menu..."
    read -r

    # Step 4: Main menu loop
    menu_main
}

main "$@"
