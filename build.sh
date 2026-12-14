#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="build/NanoShrimp.app"
mkdir -p "$app/Contents/"{MacOS,Resources} build/NanoShrimp.iconset
flags=(-swift-version 5 -target "$(uname -m)-apple-macos14.0" -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-$PWD/build/ModuleCache}")
swiftc "${flags[@]}" Sources/Posture.swift Sources/Jokes.swift Tests/main.swift -o build/NanoShrimpTests
build/NanoShrimpTests
swiftc "${flags[@]}" Tools/Icon.swift Sources/Shrimp.swift -o build/icon
build/icon
iconutil -c icns build/NanoShrimp.iconset -o "$app/Contents/Resources/NanoShrimp.icns"
plutil -lint Info.plist
cp Info.plist "$app/Contents/Info.plist"
swiftc "${flags[@]}" -O -whole-module-optimization Sources/*.swift -o "$app/Contents/MacOS/NanoShrimp"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Ready: $PWD/$app"
