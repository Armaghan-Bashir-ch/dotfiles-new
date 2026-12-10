#!/usr/bin/env bash
# Symlink tracked T3 Code theme, keybindings, and client UI settings into ~/.t3/userdata/.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T3_DIR="$HOME/.t3/userdata"

mkdir -p "$T3_DIR/themes"

link_file() {
  local src="$1"
  local dst="$2"
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then
    mv "$dst" "${dst}.pre-symlink.bak"
  fi
  ln -sfn "$src" "$dst"
  printf 'linked %s -> %s\n' "$dst" "$src"
}

link_file "$SRC_DIR/themes/midnight-pine.json" "$T3_DIR/themes/midnight-pine.json"
link_file "$SRC_DIR/themes/midnight-pine.png" "$T3_DIR/themes/midnight-pine.png"
link_file "$SRC_DIR/keybindings.json" "$T3_DIR/keybindings.json"
link_file "$SRC_DIR/client-settings.json" "$T3_DIR/client-settings.json"

echo ""
echo "To reapply the 3 T3 Code app.asar patches (DOM glass context menu, Nightly artwork, Thread Details stay-open):"
echo "  sudo python3 \"$SRC_DIR/patch-t3code.py\""
