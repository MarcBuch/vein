#!/bin/sh
# One-time setup for Vein on macOS:
#   1. Verifies Xcode Command Line Tools
#   2. Installs the pinned Blood compiler + std-store into .toolchain/
#   3. Fetches verified Blood package dependencies
#   4. Creates a persistent local code-signing cert ("Vein Local Dev") if none is present
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

. "$ROOT/scripts/toolchain.sh"

if [ "$(uname -s)" != "Darwin" ]; then
    echo "bootstrap.sh: Vein targets macOS (detected $(uname -s))" >&2
    exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
    echo "bootstrap.sh: Xcode Command Line Tools required. Run: xcode-select --install" >&2
    exit 1
fi

# 1. Install pinned Blood toolchain into repo-local .toolchain/
LOCAL_BLOOD="$ROOT/.toolchain/toolchains/v$BLOOD_VERSION/blood"
if [ ! -x "$LOCAL_BLOOD" ] || [ ! -f "$(dirname "$LOCAL_BLOOD")/std-store/sysroot.k2" ]; then
    echo "bootstrap.sh: installing Blood $BLOOD_VERSION into $ROOT/.toolchain..."
    TMP_INSTALL="$(mktemp -d)"
    trap 'rm -rf "$TMP_INSTALL"' EXIT
    curl -fsSL https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh \
        -o "$TMP_INSTALL/install.sh"
    sh "$TMP_INSTALL/install.sh" --root "$ROOT/.toolchain" --version "$BLOOD_VERSION"
fi

BLOOD="$LOCAL_BLOOD"
ensure_blood

# 2. Fetch verified package receipts so builds work offline/immediately.
"$BLOOD" pkg fetch

# 3. Persistent local code-signing cert so macOS Keychain permissions survive rebuilds.
CERT_NAME="Vein Local Dev"
if [ -n "${VEIN_CODESIGN_ID:-}" ] || security find-identity -v -p codesigning 2>/dev/null | grep -Fq "\"$CERT_NAME\""; then
    echo "bootstrap.sh: persistent code-signing identity already present in Keychain."
else
    echo "bootstrap.sh: creating persistent self-signed cert '$CERT_NAME' in login Keychain..."
    TMP_CERT="$(mktemp -d)"
    trap 'rm -rf "${TMP_INSTALL:-}" "$TMP_CERT"' EXIT
    cat > "$TMP_CERT/ext.cnf" <<CNF
[req]
distinguished_name = dn
x509_extensions = v3_codesign
prompt = no
[dn]
CN = $CERT_NAME
[v3_codesign]
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
basicConstraints = critical, CA:false
CNF
    openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
        -keyout "$TMP_CERT/key.pem" -out "$TMP_CERT/cert.pem" \
        -config "$TMP_CERT/ext.cnf" >/dev/null 2>&1
    if openssl pkcs12 -help 2>&1 | grep -q -- '-legacy'; then
        openssl pkcs12 -export -legacy -passout pass:vein \
            -inkey "$TMP_CERT/key.pem" -in "$TMP_CERT/cert.pem" \
            -out "$TMP_CERT/cert.p12" >/dev/null 2>&1
    else
        openssl pkcs12 -export -passout pass:vein \
            -inkey "$TMP_CERT/key.pem" -in "$TMP_CERT/cert.pem" \
            -out "$TMP_CERT/cert.p12" >/dev/null 2>&1
    fi
    security import "$TMP_CERT/cert.p12" -k "$HOME/Library/Keychains/login.keychain-db" \
        -P vein -T /usr/bin/codesign >/dev/null
    echo "bootstrap.sh: imported '$CERT_NAME' into login Keychain."
    echo "  To make it trusted for codesign, open Keychain Access -> '$CERT_NAME' -> Trust -> Code Signing: Always Trust (one-time)."
fi

echo "bootstrap.sh: ready. Run ./build.sh or ./scripts/store.sh test."
