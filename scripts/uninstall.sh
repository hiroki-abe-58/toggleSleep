#!/bin/bash
# Re-enables normal sleep, then removes the sudoers rule, the `togglesleep` command, the app
# and its preferences.
set -euo pipefail

APP="/Applications/ToggleSleep.app"
SUDOERS_FILE="/etc/sudoers.d/togglesleep"
CLI_LINK="/usr/local/bin/togglesleep"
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

# Only our own link: leave alone whatever else may be called togglesleep.
if [[ "$(readlink "$CLI_LINK" 2>/dev/null)" == "$APP/"* ]]; then
  echo "Removing $CLI_LINK"
  sudo /bin/rm -f "$CLI_LINK"
fi

echo "Removing $APP"
rm -rf "$APP"
defaults delete "$BUNDLE_ID" 2>/dev/null || true

cat <<EOF
Done. Remove the icon from the Dock if it is still there.
If "Launch at Login" was on, also remove ToggleSleep under
System Settings > General > Login Items.
EOF
