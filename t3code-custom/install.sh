#!/usr/bin/env bash
# Hard-link tracked T3 Code theme, keybindings, and client UI settings into ~/.t3/userdata/.
# Hard links (rather than symlinks) are required because T3 Code's theme loader ignores
# symlinks pointing outside ~/.t3/userdata/themes/. Falls back to copying across filesystems.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T3_DIR="$HOME/.t3/userdata"

mkdir -p "$T3_DIR/themes"

install_file() {
  local src="$1"
  local dst="$2"
  rm -f "$dst"
  if ln "$src" "$dst" 2>/dev/null; then
    printf 'hardlinked %s -> %s\n' "$dst" "$src"
  else
    cp -a "$src" "$dst"
    printf 'copied %s -> %s\n' "$src" "$dst"
  fi
}

install_file "$SRC_DIR/themes/midnight-pine.json" "$T3_DIR/themes/midnight-pine.json"
install_file "$SRC_DIR/themes/midnight-pine.png" "$T3_DIR/themes/midnight-pine.png"
install_file "$SRC_DIR/keybindings.json" "$T3_DIR/keybindings.json"
install_file "$SRC_DIR/client-settings.json" "$T3_DIR/client-settings.json"

echo ""
echo "To reapply the T3 Code app.asar patches (DOM glass context menu, Nightly artwork, Thread Details stay-open, sidebar auto-fit):"
echo "  sudo python3 \"$SRC_DIR/patch-t3code.py\""
