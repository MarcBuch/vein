#!/bin/sh
# Builds build/Vein.app.
set -eu
cd "$(dirname "$0")"
app=build/Vein.app
mkdir -p "$app/Contents/MacOS"
PATH="$HOME/.blood/bin:$PATH" blood build vein.main -o "$app/Contents/MacOS/vein"
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Vein</string>
<key>CFBundleExecutable</key><string>vein</string>
<key>CFBundleIdentifier</key><string>local.vein</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - "$app"
echo "built $app"
