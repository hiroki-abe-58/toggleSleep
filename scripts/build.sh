#!/bin/bash
# Builds build/ToggleSleep.app (universal: arm64 + x86_64). Needs Xcode Command Line Tools.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
APP="$BUILD/ToggleSleep.app"
MIN_MACOS="12.0"
ARCHS=(arm64 x86_64)

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Compile each architecture, then merge into one universal binary.
binaries=()
for arch in "${ARCHS[@]}"; do
  out="$BUILD/ToggleSleep-$arch"
  swiftc -O -swift-version 6 -target "$arch-apple-macos$MIN_MACOS" -o "$out" "$ROOT"/Sources/*.swift
  binaries+=("$out")
done
lipo -create -output "$APP/Contents/MacOS/ToggleSleep" "${binaries[@]}"

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT"/icon/icon-nosleep-*.png "$APP/Contents/Resources/"

# Static Finder/Dock icon shown while the app is not running.
ICONSET="$BUILD/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$ROOT/icon/icon-nosleep-off.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$ROOT/icon/icon-nosleep-off.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns -o "$APP/Contents/Resources/AppIcon.icns" "$ICONSET"

# Ad-hoc signature: required to run on Apple Silicon. Not a Developer ID signature.
# codesign rejects extended attributes (e.g. Finder info copied along with the PNGs).
xattr -cr "$APP"
codesign --force --sign - "$APP"

echo "Built $APP"
