#!/usr/bin/env bash
# Remove the installed launcher. Persistent EasyConnect state is kept by default.

set -Eeuo pipefail
IFS=$'\n\t'

INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/bin}"
TARGET="$INSTALL_DIR/easyconnect-mac"
STATE_DIR="${EC_HOME:-$HOME/.easyconnect-docker-for-mac}"

if [[ -e "$TARGET" || -L "$TARGET" ]]; then
  rm -f "$TARGET"
  printf 'Removed: %s\n' "$TARGET"
else
  printf 'Not installed: %s\n' "$TARGET"
fi

cat <<EOF2
Persistent container data and local configuration were not removed:
  $STATE_DIR

To remove the Docker container and state safely, use this before uninstalling the
launcher, or run it from the repository checkout:

  ./bin/easyconnect-mac purge
EOF2
