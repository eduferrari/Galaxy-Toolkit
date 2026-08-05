#!/usr/bin/env bash
# Galaxy Toolkit – Uninstaller

set -euo pipefail

LINK="/usr/local/bin/galaxy-toolkit"

if [[ -L "$LINK" || -f "$LINK" ]]; then
    sudo rm -f "$LINK"
    echo "✔ Uninstalled."
else
    echo "Nothing to uninstall."
fi
