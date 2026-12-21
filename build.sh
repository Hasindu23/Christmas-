#!/bin/bash
# Run from anywhere with "bash build.sh" or "bash build.sh --open".
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]]; then
    echo 'Twinkle requires macOS 13 or later and the Apple Command Line Tools.' >&2
    exit 1
fi
app="$PWD/build/Twinkle.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp Resources/*.png Resources/*.icns "$app/Contents/Resources/"
xcrun --sdk macosx swiftc -swift-version 5 -O -whole-module-optimization \
    -target "$(uname -m)-apple-macosx13.0" -module-name Twinkle \
    -framework AppKit -framework QuartzCore -framework ServiceManagement \
    Sources/*.swift -o "$app/Contents/MacOS/Twinkle"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
if [[ "${1:-}" == --open ]]; then open "$app"; fi
