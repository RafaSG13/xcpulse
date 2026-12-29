#!/bin/sh
# Builds build/XcpulseBar.app: SwiftPM does not produce app bundles.
set -eu
cd "$(dirname "$0")/.."

swift build -c release --product XcpulseBar
binary="$(swift build -c release --show-bin-path)/XcpulseBar"

app=build/XcpulseBar.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$binary" "$app/Contents/MacOS/XcpulseBar"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>com.rafasg13.xcpulse.bar</string>
    <key>CFBundleExecutable</key>
    <string>XcpulseBar</string>
    <key>CFBundleName</key>
    <string>xcpulse</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

# Ad hoc signature, enough to run on this Mac.
codesign --force --sign - "$app"
