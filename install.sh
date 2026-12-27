#!/bin/sh
# Builds Vein, installs it to /Applications and runs it as the launchd job local.vein.
# Usage: ./install.sh [opt-space|cmd-space|ctrl-space]   (default cmd-space)
set -eu

[ $# -le 1 ] || { echo "usage: ./install.sh [opt-space|cmd-space|ctrl-space]" >&2; exit 1; }
hotkey=${1-cmd-space}
case "$hotkey" in
    opt-space | cmd-space | ctrl-space) ;;
    *)
        echo "install.sh: unknown hotkey '$hotkey' (use opt-space, cmd-space or ctrl-space)" >&2
        exit 1
        ;;
esac

cd "$(dirname "$0")"
label=local.vein
domain="gui/$(id -u)"
plist="$HOME/Library/LaunchAgents/$label.plist"
app=/Applications/Vein.app
new=/Applications/.Vein.app.new.$$
old=/Applications/.Vein.app.old.$$

# State for rollback: only what this script changed is undone.
finished=0 wrote_plist=0 had_plist=0 was_loaded=0 touched=0 moved=0 placed=0
old_plist=

fail() {
    echo "install.sh: $1" >&2
    exit 1
}

loaded() {
    launchctl print "$domain/$label" >/dev/null 2>&1
}

# bootout can return before the job is really gone, so wait (bounded).
wait_gone() {
    i=0
    while loaded; do
        i=$((i + 1))
        [ "$i" -le 10 ] || return 1
        sleep 1
    done
}

rollback() {
    [ "$finished" = 1 ] && return 0
    [ "$wrote_plist" = 1 ] && echo "install.sh: failed, restoring the previous install" >&2
    rm -rf "$new"
    if [ "$touched" = 1 ]; then
        launchctl bootout "$domain/$label" 2>/dev/null || true
        wait_gone || true
    fi
    if [ "$placed" = 1 ]; then
        rm -rf "$app"
    fi
    if [ "$moved" = 1 ]; then
        mv "$old" "$app" || true
    fi
    if [ "$wrote_plist" = 1 ]; then
        if [ "$had_plist" = 1 ]; then
            printf '%s\n' "$old_plist" > "$plist"
        else
            rm -f "$plist"
        fi
    fi
    if [ "$was_loaded" = 1 ]; then
        launchctl bootstrap "$domain" "$plist" 2>/dev/null || true
    fi
    exit 1
}
trap rollback EXIT

# 1. Build. Nothing installed is touched if this fails.
if ! ./build.sh; then
    fail "build failed, nothing was installed"
fi

# 2. Copy the build next to the target and check its signature.
ditto build/Vein.app "$new"
codesign -v "$new" || fail "signature check failed for the new app"

# 3. Write the launch agent: same content as before, with the chosen hotkey.
if [ -f "$plist" ]; then
    had_plist=1
    old_plist=$(cat "$plist")
fi
mkdir -p "$(dirname "$plist")"
wrote_plist=1
cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>local.vein</string>
<key>ProgramArguments</key><array>
<string>/Applications/Vein.app/Contents/MacOS/vein</string><string>--hotkey</string><string>$hotkey</string>
</array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
<key>ProcessType</key><string>Interactive</string>
<key>LimitLoadToSessionType</key><string>Aqua</string>
</dict></plist>
EOF

# 4. Stop the running job, swap the app, start the job again.
if loaded; then
    was_loaded=1
    touched=1
    launchctl bootout "$domain/$label"
    wait_gone || fail "$label did not stop"
fi

if [ -e "$app" ]; then
    mv "$app" "$old"
    moved=1
fi
mv "$new" "$app"
placed=1

touched=1
launchctl bootstrap "$domain" "$plist"

# 5. Check that the job is running.
sleep 2
if ! launchctl print "$domain/$label" 2>/dev/null | grep -q 'state = running'; then
    fail "$label is not running (see: launchctl print $domain/$label)"
fi

finished=1
if [ -e "$old" ]; then
    rm -rf "$old"
fi
echo "Vein installed with $hotkey and running as $label."
