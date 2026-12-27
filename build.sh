#!/bin/sh
# Builds build/Vein.app.
set -eu
cd "$(dirname "$0")"
app=build/Vein.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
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
# OpenMono, with its licence (SIL OFL 1.1). Before signing: the signature covers Resources.
cp assets/fonts/OpenMono-Regular.ttf assets/fonts/OpenMono-Bold.ttf "$app/Contents/Resources/"
cp assets/fonts/OFL.txt "$app/Contents/Resources/OpenMono-OFL.txt"
codesign --force --sign - "$app"
echo "built $app"
