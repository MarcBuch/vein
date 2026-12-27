# Vein

A small, predictable app launcher for macOS, written in [Blood](https://github.com/anomalyco/blood).

Install (builds, copies to `/Applications/Vein.app` and starts it as the launchd job `local.vein`):

```sh
./install.sh
```

Press the hotkey (Cmd-Space by default), type, press Enter. Arrow keys move, Escape or clicking
elsewhere closes, and Cmd-Q in the panel quits Vein. After Cmd-Q, start it again with:

```sh
launchctl kickstart gui/$(id -u)/local.vein
```

Enter starts the app through macOS directly (no shell) and brings it to the front. If macOS
refuses, Vein prints the reason to stderr. The list of apps is read again at a summon only if one
of the folders it came from changed (an app installed, removed or renamed in `/Applications`,
`/System/Applications`, `~/Applications` or one folder inside them); this is a check of each
folder's modification time. It can miss a change that leaves that time unchanged (on a file system
with coarse timestamps, or a tool that resets times) and Finder being moved; restart Vein
if that ever happens.

To choose another hotkey, run `./install.sh opt-space` or `./install.sh ctrl-space`. To use
Cmd-Space, free it in your other launcher first.

## Clipboard history

Option-V opens the same panel on what you copied, newest first. Type to search the text and the
app name. Enter or a click puts that text on the clipboard and closes the panel; then press Cmd-V
in the app you were in (Vein doesn't type for you). Cmd-Backspace deletes the selected entry.
Down past the eighth row scrolls; every entry is reachable. Each row shows one line of the text,
then the app it came from and its age.

In the panel, a mode's hotkey closes the panel if that mode is open, and the other mode's hotkey
switches to it. Every opening starts with an empty search.

Choose the hotkey with `--clip-hotkey opt-v|cmd-shift-v|ctrl-v|off` (the default is `opt-v`). If
another app already has it, Vein says so and carries on as a launcher with no clipboard history.
`off` does the same on purpose: with no hotkey there is no way to see the history, so nothing is
recorded.

**What is recorded:** plain text only, checked about twice a second while Vein runs; what was on
the clipboard when Vein started is not recorded. Entries up to 100,000 bytes each, at most 200
entries and 2 MB in all; the oldest go first. Copying the same text again moves it to the top.
Skipped: copies the source app marked private (password managers, concealed or transient
copies), copied files, images, empty or blank text. The source app is whichever app is in front
when Vein notices the copy.

**Where it is stored:** `~/Library/Application Support/Vein/clips.sealed`, readable only by you.
The file is encrypted and authenticated (AES-256 and HMAC-SHA256); the key is kept in your login
keychain as "Vein Clipboard", so macOS may ask once to allow it. Nothing is ever written
unencrypted, and clipboard contents are never printed or logged. If the file can't be read or
decrypted, Vein keeps the history in memory for that run, says so, and leaves the file alone.

**To delete it:** quit Vein and remove the file (`rm ~/Library/Application\ Support/Vein/clips.sealed`),
or delete the whole Vein folder. Delete the "Vein Clipboard" keychain item as well to drop the
key. Cmd-Backspace in the panel removes one entry.

To uninstall:

```sh
launchctl bootout gui/$(id -u)/local.vein
rm ~/Library/LaunchAgents/local.vein.plist
rm -rf /Applications/Vein.app
```

Your picks and clipboard history stay in `~/Library/Application Support/Vein`. Delete that folder
too to remove them.

**Order:** the app you taught it, then whole name, start of name, start of a word, initials (`vsc`),
part of the name, scattered letters. Ties go to the shorter name, then the alphabet. Picking the
same app twice in a row for the same text teaches it; it takes two different picks in a row to
replace it.

Picks are stored in `~/Library/Application Support/Vein/picks.tsv`. Delete the file to start over.
Vein makes no network requests.

The code is two packages. `panel/` decides what to show and has no access to files, the clipboard,
the network or the clock. `main/` does everything that touches macOS and can't use the network or
start other programs through Blood. The compiler enforces most of this through `caps` in each
`package.blood`; `main/boundary_tests.blood` checks the rest and says how to fix what it finds.

| File | Holds |
|---|---|
| `panel/rank.blood` | matching and order |
| `panel/picks.blood` | learning and recent apps |
| `panel/clips.blood` | clipboard history: adding, searching, the saved format |
| `panel/panel.blood` | what the panel shows and what keys do, in both modes |
| `main/apps.blood` | finding installed apps, and noticing that a folder changed |
| `main/clipstore.blood` | sealing and writing `clips.sealed`, and reading it back |
| `main/native.blood`, `main/native/` | clipboard, frontmost app, launching and encryption through macOS |
| `main/main.blood` | hotkeys, window, clipboard watching, benchmarks |

`blood test` runs the tests. `vein --shot-clips FILE QUERY` draws clipboard mode from made-up
entries into a PNG. `build/Vein.app/Contents/MacOS/vein --bench-live` times the real panel.
