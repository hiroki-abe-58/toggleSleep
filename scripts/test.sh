#!/bin/bash
# Runs the unit tests. Extra arguments go to `swift test`, e.g. --filter SleepControllerTests.
set -euo pipefail

cd "$(dirname "$0")/.."

flags=()
developer_dir="$(xcode-select -p)"
# Xcode finds Swift Testing by itself. The Command Line Tools ship it too, but outside the
# default search paths, and without the module of its Foundation overlay: a test file that
# imports both Foundation and Testing only compiles with cross-import overlays turned off.
if [[ "$developer_dir" == */CommandLineTools ]]; then
  frameworks="$developer_dir/Library/Developer/Frameworks"
  flags=(
    -Xswiftc -F -Xswiftc "$frameworks"
    -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays
    -Xlinker -F -Xlinker "$frameworks"
    -Xlinker -rpath -Xlinker "$frameworks"
  )
fi

# ${flags[@]+...}: bash 3.2, the one macOS ships, treats an empty array as unset under `set -u`.
swift test ${flags[@]+"${flags[@]}"} "$@"
