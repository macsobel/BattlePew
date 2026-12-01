#!/usr/bin/env bash
set -euo pipefail

# Installs a BattlePew AppImage into standard XDG user directories:
#   ~/.local/bin/BattlePew.AppImage
#   ~/.local/share/applications/battlepew.desktop
#   ~/.local/share/icons/hicolor/256x256/apps/battlepew.png
# Works on Ubuntu, SteamOS (survives system updates), and other Linux distros.

APPIMAGE_SRC="${1:-}"
if [ -z "$APPIMAGE_SRC" ]; then
  # Try to auto-detect a downloaded AppImage in ~/Downloads or current directory
  APPIMAGE_SRC="$(ls -t ./BattlePew-Linux-*.AppImage "$HOME/Downloads"/BattlePew-Linux-*.AppImage 2>/dev/null | head -n 1 || true)"
fi

if [ -z "$APPIMAGE_SRC" ] || [ ! -f "$APPIMAGE_SRC" ]; then
  echo "Usage: $0 /path/to/BattlePew-Linux-*.AppImage" >&2
  exit 1
fi

BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/hicolor/256x256/apps"

mkdir -p "$BIN_DIR" "$APP_DIR" "$ICON_DIR"

APPIMAGE_DEST="$BIN_DIR/BattlePew.AppImage"
echo "Installing AppImage to $APPIMAGE_DEST..."
install -m 0755 "$APPIMAGE_SRC" "$APPIMAGE_DEST"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ICON="$SCRIPT_DIR/../battletag/static/icon.png"
if [ -f "$REPO_ICON" ]; then
  install -m 0644 "$REPO_ICON" "$ICON_DIR/battlepew.png"
fi

cat > "$APP_DIR/battlepew.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=BattlePew
Comment=Arena Master Control Center for Battle Tag
Exec=$APPIMAGE_DEST
Icon=battlepew
Categories=Game;
Terminal=false
EOF

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
fi

echo "Installed! BattlePew is now in your Application Menu."
echo "Tip: On Steam Deck, you can also right-click BattlePew in the Application Menu -> 'Add to Steam'."
