#!/usr/bin/env bash
# Galaxy Toolkit – Menu module

# Display the main menu and handle selection.
menu_main() {
    while true; do
        print_banner

        echo -e "  ${CLR_WHITE}[1]${CLR_RESET} Device Information"
        echo -e "  ${CLR_WHITE}[2]${CLR_RESET} Analyze Device"
        echo -e "  ${CLR_WHITE}[3]${CLR_RESET} Backup"
        echo -e "  ${CLR_WHITE}[4]${CLR_RESET} Debloat"
        echo -e "  ${CLR_WHITE}[5]${CLR_RESET} Optimize"
        echo -e "  ${CLR_WHITE}[6]${CLR_RESET} Restore"
        echo -e "  ${CLR_WHITE}[7]${CLR_RESET} Generate Report"
        echo -e "  ${CLR_WHITE}[0]${CLR_RESET} Exit"
        echo
        echo -ne "  Select: "
        read -r choice

        case "$choice" in
            1) menu_device_info ;;
            2) analyze_full ;;
            3) menu_backup ;;
            4) menu_debloat ;;
            5) menu_optimize ;;
            6) menu_not_implemented "Restore" ;;
            7) menu_not_implemented "Generate Report" ;;
            0) menu_exit ;;
            *) print_warn "Invalid option" ;;
        esac

        echo
        echo -ne "  Press Enter to continue..."
        read -r
    done
}

# Show device information
menu_device_info() {
    echo
    device_detect || { print_fail "Could not refresh device info"; return; }
    device_print_summary
}

# Optimize submenu
menu_optimize() {
    echo
    echo -e "  ${CLR_BOLD}Optimize${CLR_RESET}"
    echo
    echo -e "  ${CLR_WHITE}[1]${CLR_RESET} Apply all optimizations"
    echo -e "  ${CLR_WHITE}[2]${CLR_RESET} Interactive (choose which)"
    echo -e "  ${CLR_WHITE}[0]${CLR_RESET} Back"
    echo
    echo -ne "  Select: "
    read -r choice

    case "$choice" in
        1) optimize_full ;;
        2) optimize_interactive ;;
        0) return ;;
        *) print_warn "Invalid option" ;;
    esac
}

# Debloat submenu
menu_debloat() {
    echo
    echo -e "  ${CLR_BOLD}Debloat${CLR_RESET}"
    echo
    echo -e "  ${CLR_WHITE}[1]${CLR_RESET} Remove all bloatware"
    echo -e "  ${CLR_WHITE}[2]${CLR_RESET} Interactive (choose packages)"
    echo -e "  ${CLR_WHITE}[0]${CLR_RESET} Back"
    echo
    echo -ne "  Select: "
    read -r choice

    case "$choice" in
        1) debloat_run ;;
        2) debloat_interactive ;;
        0) return ;;
        *) print_warn "Invalid option" ;;
    esac
}

# Backup submenu
menu_backup() {
    echo
    echo -e "  ${CLR_BOLD}Backup${CLR_RESET}"
    echo
    echo -e "  ${CLR_WHITE}[1]${CLR_RESET} Create full backup"
    echo -e "  ${CLR_WHITE}[2]${CLR_RESET} List existing backups"
    echo -e "  ${CLR_WHITE}[0]${CLR_RESET} Back"
    echo
    echo -ne "  Select: "
    read -r choice

    case "$choice" in
        1) backup_full ;;
        2) backup_list ;;
        0) return ;;
        *) print_warn "Invalid option" ;;
    esac
}

# Placeholder for unimplemented features
menu_not_implemented() {
    echo
    print_warn "$1 – coming in a future commit"
    log_info "User selected: $1 (not implemented)"
}

# Exit cleanly
menu_exit() {
    echo
    log_info "User exited"
    echo -e "  ${CLR_CYAN}Goodbye!${CLR_RESET}"
    echo
    exit 0
}
