#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RULE_SRC="$SCRIPT_DIR/99-ubiconnect.rules"
RULE_DEST="/etc/udev/rules.d/99-ubiconnect.rules"

if [ ! -f "$RULE_SRC" ]; then
  echo "Error: Could not find $RULE_SRC" >&2
  exit 1
fi

echo "Installing UbiConnect udev rules to $RULE_DEST..."
sudo install -m 0644 "$RULE_SRC" "$RULE_DEST"
sudo udevadm control --reload-rules
sudo udevadm trigger --action=add --subsystem-match=hidraw --subsystem-match=usb

echo "Done! If your UbiConnect dongle is already plugged in, unplug and replug it once."
