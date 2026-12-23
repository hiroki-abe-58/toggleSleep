#!/bin/bash
# Builds ToggleSleep, installs it to /Applications, links the `togglesleep` command, and
# installs a sudoers rule that lets the current user run exactly
# `/usr/bin/pmset -a disablesleep 0|1` as root without a password.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="ToggleSleep.app"
INSTALL_DIR="/Applications"
# sudo ignores files in sudoers.d whose name contains '.' or ends with '~'.
SUDOERS_FILE="/etc/sudoers.d/togglesleep"
# /usr/local/bin is on the default PATH, but does not exist on a fresh Apple Silicon Mac.
CLI_DIR="/usr/local/bin"
CLI_LINK="$CLI_DIR/togglesleep"

if [[ $EUID -eq 0 ]]; then
  echo "Run this as your normal user, not with sudo. It asks for your password when needed." >&2
  exit 1
fi

user="$(id -un)"
# The name goes into a sudoers line: reject anything that could change its meaning.
if [[ ! "$user" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]]; then
  echo "Unsupported user name: $user" >&2
  exit 1
fi

"$ROOT/scripts/build.sh"

echo "Installing $APP_NAME to $INSTALL_DIR"
pkill -x ToggleSleep || true
ditto "$ROOT/build/$APP_NAME" "$INSTALL_DIR/$APP_NAME"

rule="$(mktemp)"
trap 'rm -f "$rule"' EXIT
cat > "$rule" <<EOF
# Installed by ToggleSleep: https://github.com/hiroki-abe-58/toggleSleep
# Lets $user run exactly these two commands as root without a password. Nothing else.
$user ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
EOF
/usr/sbin/visudo -cqf "$rule"

echo "Installing sudoers rule to $SUDOERS_FILE (macOS asks for your password once)"
sudo /usr/bin/install -m 0440 -o root -g wheel "$rule" "$SUDOERS_FILE"
# Check the whole sudoers configuration; roll back on failure so sudo keeps working.
if ! sudo /usr/sbin/visudo -cq; then
  sudo /bin/rm -f "$SUDOERS_FILE"
  echo "sudoers validation failed; the rule was removed." >&2
  exit 1
fi

echo "Linking $CLI_LINK"
sudo /bin/mkdir -p "$CLI_DIR"
sudo /bin/ln -sf "$INSTALL_DIR/$APP_NAME/Contents/SharedSupport/bin/togglesleep" "$CLI_LINK"

# Prove the rule works without a password: forget the cached credentials, then re-apply
# the current value (a no-op).
current="$(/usr/bin/pmset -g | awk '$1 == "SleepDisabled" { print $2 }')"
sudo -k
if ! sudo -n /usr/bin/pmset -a disablesleep "$current"; then
  echo "The rule is installed but sudo still asks for a password." >&2
  echo "Check that /etc/sudoers contains '#includedir /private/etc/sudoers.d'." >&2
  exit 1
fi

cat <<EOF

Done. Next:
  1. Open $INSTALL_DIR/$APP_NAME (this first launch toggles the setting).
  2. Right-click its Dock icon > Options > Keep in Dock.
Green = sleep disabled, gray = normal sleep.
From a terminal: togglesleep help
EOF
