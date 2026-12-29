#!/usr/bin/env bash
# Isolated hot-reload dev loop for Vein:
# - Uses isolated state under $VEIN_DEV_HOME (default: ~/.vein-dev) via VEIN_DATA_DIR
# - Uses isolated Blood store under .blood/hot-store
# - Builds & signs build/Vein Dev.app (bundle id: local.vein.dev)
# - Runs with --hotkey opt-space --clip-hotkey off by default so it doesn't collide with installed Vein
# - Watches panel/ and main/ via the dev/ Blood workspace member and restarts on edits
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

. "$ROOT/scripts/toolchain.sh"
ensure_blood

UNSIGNED="${VEIN_UNSIGNED:-0}"
HOTKEY="opt-space"
CLIP_HOTKEY="off"
EXTRA_ARGS=()

while [ $# -gt 0 ]; do
    case "$1" in
        --unsigned) UNSIGNED=1; shift ;;
        --hotkey) HOTKEY="$2"; shift 2 ;;
        --clip-hotkey) CLIP_HOTKEY="$2"; shift 2 ;;
        -h|--help)
            cat <<'EOF'
usage: scripts/dev.sh [--unsigned] [--hotkey opt-space|cmd-space|ctrl-space] [--clip-hotkey opt-v|cmd-shift-v|ctrl-v|off] [extra vein args...]

Environment:
  VEIN_DEV_HOME     Isolated dev data directory (default: ~/.vein-dev)
  VEIN_UNSIGNED     Set to 1 to skip codesigning
  VEIN_CODESIGN_ID  Explicit codesigning identity
EOF
            exit 0
            ;;
        *) EXTRA_ARGS+=("$1"); shift ;;
    esac
done

export VEIN_DEV_HOME="${VEIN_DEV_HOME:-$HOME/.vein-dev}"
export VEIN_DATA_DIR="$VEIN_DEV_HOME"
mkdir -p "$VEIN_DEV_HOME"
chmod 0700 "$VEIN_DEV_HOME" 2>/dev/null || true

DB="$ROOT/.blood/hot-store"
APP="$ROOT/build/Vein Dev.app"
BIN="$APP/Contents/MacOS/vein-dev"
WATCH_BIN="$ROOT/build/vein-dev-watch"

SIGN_ID=""
if [ "$UNSIGNED" != "1" ]; then
    if [ -n "${VEIN_CODESIGN_ID:-}" ]; then
        SIGN_ID="$VEIN_CODESIGN_ID"
    elif security find-identity -v -p codesigning 2>/dev/null | grep -Fq '"Vein Local Dev"'; then
        SIGN_ID="Vein Local Dev"
    fi
fi

sign_dev_app() {
    if [ "$UNSIGNED" = "1" ]; then
        return 0
    elif [ -n "$SIGN_ID" ]; then
        codesign --force --timestamp=none --sign "$SIGN_ID" "$APP" >/dev/null 2>&1
    else
        codesign --force --sign - "$APP" >/dev/null 2>&1
    fi
}

build_dev_bundle() {
    mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
    "$BLOOD" --db "$DB" build vein.main -o "$BIN.stage"
    rm -f "$BIN.stage.publish.lock"
    mv -f "$BIN.stage" "$BIN"
    cat > "$APP/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Vein Dev</string>
<key>CFBundleExecutable</key><string>vein-dev</string>
<key>CFBundleIdentifier</key><string>local.vein.dev</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0-dev</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
    cp assets/fonts/OpenMono-Regular.ttf assets/fonts/OpenMono-Bold.ttf "$APP/Contents/Resources/"
    cp assets/fonts/OFL.txt "$APP/Contents/Resources/OpenMono-OFL.txt"
    sign_dev_app
}

now_ms() {
    echo $(( $(date +%s) * 1000 ))
}

APP_PID=""
WATCH_PID=""
WATCH_DIR=""

launch_dev_app() {
    "$BIN" \
        --hotkey "$HOTKEY" \
        --clip-hotkey "$CLIP_HOTKEY" \
        ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} &
    APP_PID=$!
}

stop_dev_app() {
    if [ -n "$APP_PID" ] && kill -0 "$APP_PID" 2>/dev/null; then
        kill -TERM "$APP_PID" 2>/dev/null || true
        wait "$APP_PID" 2>/dev/null || true
    fi
    APP_PID=""
}

cleanup() {
    if [ -n "$WATCH_PID" ] && kill -0 "$WATCH_PID" 2>/dev/null; then
        kill -TERM "$WATCH_PID" 2>/dev/null || true
        wait "$WATCH_PID" 2>/dev/null || true
    fi
    WATCH_PID=""
    stop_dev_app
    if [ -n "$WATCH_DIR" ]; then
        rm -rf "$WATCH_DIR"
        WATCH_DIR=""
    fi
}
trap cleanup EXIT
trap 'cleanup; exit 0' INT TERM

echo "[dev] VEIN_DATA_DIR=$VEIN_DATA_DIR"
echo "[dev] store=$DB"
"$BLOOD" pkg fetch
build_dev_bundle
"$BLOOD" --db "$DB" build vein_dev.main -o "$WATCH_BIN"

launch_dev_app
echo "[dev] launched Vein Dev (pid=$APP_PID, hotkey=$HOTKEY, clip-hotkey=$CLIP_HOTKEY)"

WATCH_DIR="$(mktemp -d)"
WATCH_FIFO="$WATCH_DIR/watch.fifo"
mkfifo "$WATCH_FIFO"
"$WATCH_BIN" "$ROOT" > "$WATCH_FIFO" &
WATCH_PID=$!

while IFS= read -r batch_line; do
    [ -n "$batch_line" ] || continue
    CHANGED=()
    IFS=$'\t' read -r -a BATCH_PATHS <<< "$batch_line"
    for rel in "${BATCH_PATHS[@]}"; do
        case "$rel" in
            *.blood|*.m|*.c|*.h) CHANGED+=("$rel") ;;
        esac
    done
    [ "${#CHANGED[@]}" -gt 0 ] || continue

    t0="$(now_ms)"
    if "$BLOOD" --db "$DB" check; then
        t1="$(now_ms)"
        if "$BLOOD" --db "$DB" build vein.main -o "$BIN.stage"; then
            rm -f "$BIN.stage.publish.lock"
            mv -f "$BIN.stage" "$BIN"
            sign_dev_app || true
            t2="$(now_ms)"
            stop_dev_app
            launch_dev_app
            t3="$(now_ms)"
            echo "[dev] reloaded (${#CHANGED[@]} file): check_ms=$((t1 - t0)) build_ms=$((t2 - t1)) restart_ms=$((t3 - t2)) pid=$APP_PID"
        else
            echo "[dev] build failed; keeping running instance alive (pid=$APP_PID)" >&2
        fi
    else
        echo "[dev] check failed (${CHANGED[*]}); keeping running instance alive (pid=$APP_PID)" >&2
    fi
done < "$WATCH_FIFO"
