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
            2) menu_not_implemented "Analyze Device" ;;
            3) menu_not_implemented "Backup" ;;
            4) menu_not_implemented "Debloat" ;;
            5) menu_not_implemented "Optimize" ;;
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
