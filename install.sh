#!/usr/bin/env bash
# Galaxy Toolkit – Installer
# Creates a symlink in /usr/local/bin for global access.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BINARY="${SCRIPT_DIR}/galaxy-toolkit.sh"
LINK="/usr/local/bin/galaxy-toolkit"

if [[ ! -f "$BINARY" ]]; then
    echo "Error: galaxy-toolkit.sh not found in ${SCRIPT_DIR}"
    exit 1
fi

chmod +x "$BINARY"

if [[ -L "$LINK" || -f "$LINK" ]]; then
    echo "Removing existing link at ${LINK}..."
    sudo rm -f "$LINK"
fi

sudo ln -s "$BINARY" "$LINK"
echo "✔ Installed. Run with: galaxy-toolkit"
