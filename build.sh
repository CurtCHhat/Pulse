#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=.build/Pulse.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swiftc -O -whole-module-optimization -parse-as-library -target arm64-apple-macos14.0 Sources/*.swift -o "$app/Contents/MacOS/Pulse"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Pulse.icns "$app/Contents/Resources/"
codesign --force --sign - "$app"
