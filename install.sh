#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_SCRIPT="${SCRIPT_DIR}/bin/gh-wipe.sh"
INSTALL_DIR="${HOME}/.local/bin"
TARGET="${INSTALL_DIR}/gh-wipe"

mkdir -p "$INSTALL_DIR"
cp "$SOURCE_SCRIPT" "$TARGET"
chmod +x "$TARGET"

echo "Installed gh-wipe to ${TARGET}"

if [[ ":$PATH:" != *":${INSTALL_DIR}:"* ]]; then
  echo ""
  echo "Note: ${INSTALL_DIR} is not currently in your PATH."
  echo "Add this line to your ~/.bashrc or ~/.zshrc:"
  echo "  export PATH="\$HOME/.local/bin:\$PATH""
fi
