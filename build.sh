#!/bin/sh
# Builds build/Vein.app.
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

. "$ROOT/scripts/toolchain.sh"
ensure_blood

DB="${BLOOD_DB:-$ROOT/.blood/store}"
app=build/Vein.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
"$BLOOD" pkg fetch
"$ROOT/scripts/style-lint.sh"
"$BLOOD" --db "$DB" lint panel main dev
"$BLOOD" --db "$DB" build vein.main -o "$app/Contents/MacOS/vein"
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
SIGN_ID="${VEIN_CODESIGN_ID:-}"
if [ -z "$SIGN_ID" ] && security find-identity -v -p codesigning 2>/dev/null | grep -Fq '"Vein Local Dev"'; then
    SIGN_ID="Vein Local Dev"
fi
if [ -n "$SIGN_ID" ]; then
    codesign --force --timestamp=none --sign "$SIGN_ID" "$app"
    echo "built $app (signed with $SIGN_ID)"
else
    codesign --force --sign - "$app"
    echo "built $app (ad-hoc signed; run ./scripts/bootstrap.sh for a persistent dev cert)"
fi
