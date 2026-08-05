#!/usr/bin/env bash
# Galaxy Toolkit – Utility functions

# Print a success mark
print_ok() {
    echo -e "  ${CLR_GREEN}✔${CLR_RESET} $*"
}

# Print a failure mark
print_fail() {
    echo -e "  ${CLR_RED}✘${CLR_RESET} $*"
}

# Print a warning mark
print_warn() {
    echo -e "  ${CLR_YELLOW}⚠${CLR_RESET} $*"
}

# Print a key-value pair with dots alignment
# Usage: print_kv "Label" "Value" [width]
print_kv() {
    local label="$1"
    local value="$2"
    local width="${3:-15}"
    local dots
    dots=$(printf '.%.0s' $(seq 1 $((width - ${#label}))))
    echo -e "  ${CLR_CYAN}${label}${CLR_GRAY}${dots}${CLR_RESET}${value}"
}

# Print a separator line
print_separator() {
    local char="${1:-═}"
    local width="${2:-47}"
    printf '%0.s'"$char" $(seq 1 "$width")
    echo
}

# Print the banner
print_banner() {
    local version
    version="$(cat "${PROJECT_ROOT}/VERSION" 2>/dev/null || echo "?.?.?")"

    echo
    echo -e "${CLR_CYAN}"
    print_separator "═"
    printf " Samsung Galaxy Toolkit\n"
    printf " Version %s\n" "$version"
    print_separator "═"
    echo -e "${CLR_RESET}"
}

# Abort with error message and exit code
die() {
    log_error "$@"
    exit 1
}
