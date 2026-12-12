#!/bin/bash
# Re-enables normal sleep, then removes the sudoers rule, the app and its preferences.
set -euo pipefail

APP="/Applications/ToggleSleep.app"
SUDOERS_FILE="/etc/sudoers.d/togglesleep"
BUNDLE_ID="io.github.hiroki-abe-58.ToggleSleep"

if [[ $EUID -eq 0 ]]; then
  echo "Run this as your normal user, not with sudo." >&2
  exit 1
fi

pkill -x ToggleSleep || true

echo "Re-enabling sleep (pmset -a disablesleep 0)"
sudo /usr/bin/pmset -a disablesleep 0

echo "Removing $SUDOERS_FILE"
sudo /bin/rm -f "$SUDOERS_FILE"

echo "Removing $APP"
rm -rf "$APP"
defaults delete "$BUNDLE_ID" 2>/dev/null || true

echo "Done. Remove the icon from the Dock if it is still there."
