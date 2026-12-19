#!/bin/bash
# Builds build/ToggleSleep.app (universal: arm64 + x86_64), with the `togglesleep` command
# inside it. Needs Swift 6: Xcode 16 or its Command Line Tools, or later.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
APP="$BUILD/ToggleSleep.app"
# Not in Contents/MacOS: on a case-insensitive volume `togglesleep` would be the app itself.
CLI="$APP/Contents/SharedSupport/bin/togglesleep"
ARCHS=(arm64 x86_64)

cd "$ROOT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$(dirname "$CLI")"

# Compile each architecture, then merge into universal binaries.
app_slices=()
cli_slices=()
for arch in "${ARCHS[@]}"; do
  swift build -c release --arch "$arch"
  bin="$(swift build -c release --arch "$arch" --show-bin-path)"
  app_slices+=("$bin/ToggleSleep")
  cli_slices+=("$bin/ToggleSleepCLI")
done
lipo -create -output "$APP/Contents/MacOS/ToggleSleep" "${app_slices[@]}"
lipo -create -output "$CLI" "${cli_slices[@]}"

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT"/icon/icon-nosleep-*.png "$APP/Contents/Resources/"

# Translations. Converting also validates them: a syntax error would otherwise only show up
# as raw keys in the menu.
for lproj in "$ROOT"/Resources/*.lproj; do
  dest="$APP/Contents/Resources/$(basename "$lproj")"
  mkdir -p "$dest"
  plutil -convert binary1 -o "$dest/Localizable.strings" "$lproj/Localizable.strings"
done

# Static Finder/Dock icon shown while the app is not running.
ICONSET="$BUILD/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$ROOT/icon/icon-nosleep-off.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$ROOT/icon/icon-nosleep-off.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns -o "$APP/Contents/Resources/AppIcon.icns" "$ICONSET"

# Ad-hoc signatures: required to run on Apple Silicon. Not a Developer ID signature.
# codesign rejects extended attributes (e.g. Finder info copied along with the PNGs).
# The command first: the app's signature seals everything inside the bundle.
xattr -cr "$APP"
codesign --force --sign - "$CLI"
codesign --force --sign - "$APP"

echo "Built $APP"
