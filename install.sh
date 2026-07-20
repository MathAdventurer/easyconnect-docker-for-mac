#!/usr/bin/env bash
# Install easyconnect-mac into a user-writable bin directory.

set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE="$SCRIPT_DIR/bin/easyconnect-mac"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/bin}"
TARGET="$INSTALL_DIR/easyconnect-mac"

if [[ ! -f "$SOURCE" ]]; then
  printf 'error: launcher not found: %s\n' "$SOURCE" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR"
install -m 0755 "$SOURCE" "$TARGET"

printf 'Installed: %s\n' "$TARGET"
case ":${PATH:-}:" in
  *":$INSTALL_DIR:"*) ;;
  *)
    cat <<EOF2

$INSTALL_DIR is not currently in PATH.
For zsh (the macOS default shell), run:

  echo 'export PATH="$INSTALL_DIR:\$PATH"' >> ~/.zshrc
  source ~/.zshrc

Then verify:

  easyconnect-mac version
EOF2
    ;;
esac
