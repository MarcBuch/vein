



# Vein

A small, predictable launcher for apps and clipboard history on macOS, written in [Blood](https://github.com/anomalyco/blood).

https://github.com/user-attachments/assets/c49f4295-9f83-4d0c-aa96-9208b69563bf

Install (builds, copies to `/Applications/Vein.app` and starts it as the launchd job `local.vein`):

```sh
./install.sh
```

Press the hotkey (Cmd-Space by default), type, press Enter. The panel opens on what you opened
with it last. What you type searches the names of apps and the text of what you copied, in one list: apps
first, then clips. Clips appear only once you type or press the clipboard hotkey, so opening the
panel never shows what you copied. The letters that matched are marked. Arrow keys move, Escape or
clicking elsewhere closes, and Cmd-Q in the panel quits Vein. After Cmd-Q, start it again with:

```sh
launchctl kickstart gui/$(id -u)/local.vein
```

Type a sum and its answer comes first, selected: `1+1`, or `=1+1` with a leading equals sign. The
operators are `+`, `-`, `*` and `/`, `^` for powers (`2^10`), and brackets; `×`, `÷` and `−` work
too. Write the decimal sign as a dot (`1.5`). Commas are refused, so `1,280` gives no answer, and
without the `=` a text needs an operator, so `2048` is only a search. Enter or a click puts the
answer on the clipboard and closes the panel. Answers are never added to the clipboard history.

Cmd-K, or a click on Actions, opens a menu for the selected row. Arrow keys and Enter work in it,
and Escape closes only the menu. Two of its actions also have keys that work without it:

| Action | For | Key |
|---|---|---|
| Open | an app | Enter |
| Show in Finder | an app | Cmd-Enter |
| Keep the Mac awake / Let the Mac sleep | Caffeinate | Enter |
| Forget the pick for what you typed | what you taught Vein for it | |
| Put on the clipboard | a clip or an answer | Enter |
| Delete | a clip | Cmd-Backspace |

The panel follows the light or dark appearance of the Mac each time it opens. The drop on the
"Nothing matches" screen moves, unless Reduce Motion is on in the Accessibility settings.

<img src="docs/nothing-matches.png" width="480" alt="The &quot;Nothing matches&quot; screen: a red drop drawn in text characters">

Enter starts the app through macOS directly (no shell) and brings it to the front. If macOS
refuses, Vein prints the reason to stderr. The list of apps is read again at a summon only if one
of the folders it came from changed (an app installed, removed or renamed in `/Applications`,
`/System/Applications`, `~/Applications` or one folder inside them); this is a check of each
folder's modification time. It can miss a change that leaves that time unchanged (on a file system
with coarse timestamps, or a tool that resets times) and Finder being moved; restart Vein
if that ever happens.

To choose another hotkey, run `./install.sh opt-space` or `./install.sh ctrl-space`. To use
Cmd-Space, free it in your other launcher first.

## Caffeinate

Type `caf` and press Enter: the Mac stays awake, the panel closes, and Vein runs
`/usr/bin/caffeinate -di -w <Vein's process id>` (no shell). `-di` keeps both the display and
the system from sleeping. Do the same again to stop it; the row says Start or Stop at the bottom
and "On" in its right column while it runs. It is found by the start of its name, ranks like an
app and is listed among what you opened last. It ends when Vein quits, or if Vein crashes, and
if you kill it yourself the row goes back to "Vein" the next time the panel opens. It is only a
way to prevent idle sleep: closing the lid still sleeps the Mac.

While it runs, Vein's drop with an open eye sits in the menu bar; click it and choose "Let the Mac sleep" to stop.
The icon goes when caffeinate ends, also if you kill it yourself.

## Clipboard history

<img src="docs/clipboard.png" width="640" alt="Clipboard mode with made-up clips, newest first; the selected one shows five lines of code">

Option-V opens the same panel on only what you copied, newest first. So does "Clipboard
history" in the app search. It is found by the start of its name and ranks like an app: open it twice
in a row from `cl`, say, and it comes first for `cl`. From `clip` on it is first anyway, behind only
an app you taught Vein for that text. Once opened from the search, it is also listed among what you
opened last. Type to search the text and
the app name. Enter or a click puts that text on the clipboard and closes the panel; then press
Cmd-V in the app you were in (Vein doesn't type for you). Cmd-Backspace deletes the selected clip,
here and among the apps; with an app selected it clears what you typed. Down past the eighth row
scrolls; every entry is reachable. Each row shows one line of the text, its age and the icon of the
app it came from, or a plain one if Vein doesn't list that app. The selected clip shows up to five
lines. Something copied while the panel is open is listed once you type or open it again, so rows
never move under the pointer.

In the panel, a mode's hotkey closes the panel if that mode is open, and the other mode's hotkey
switches to it. Backspace in an empty clipboard search also goes back to the app search;
holding it to clear the text stops there. Every opening starts with an empty search.

Choose the hotkey with `--clip-hotkey opt-v|cmd-shift-v|ctrl-v|off` (the default is `opt-v`). If
another app already has it, Vein says so and carries on as a launcher with no clipboard history.
`off` does the same on purpose: nothing is recorded, and typing `clipboard` doesn't offer the
history.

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
key. Cmd-Backspace in the panel removes the selected clip.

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
replace it. A small drop marks the app you taught it. To undo that, type the same text, press Cmd-K
on the app and choose "Forget the pick"; it then ranks like any other app for that text. All of this
goes for "Clipboard history" and "Caffeinate" too.

Picks are stored in `~/Library/Application Support/Vein/picks.tsv`. Delete the file to start over.
Vein makes no network requests.

The code is two packages. `panel/` decides what to show and has no access to files, the clipboard,
the network or the clock. `main/` does everything that touches macOS and can't use the network or
start other programs through Blood; the one program Vein starts, `caffeinate`, is started by
`main/native/` through macOS. The compiler enforces most of this through `caps` in each
`package.blood`; `main/boundary_tests.blood` checks the rest and says how to fix what it finds.

| File | Holds |
|---|---|
| `panel/rank.blood` | matching and order |
| `panel/math.blood` | calculations typed into the search, and how their answers are written |
| `panel/picks.blood` | learning and recent apps |
| `panel/clips.blood` | clipboard history: adding, searching, the saved format |
| `panel/panel.blood` | what keys do, and the rows they choose, in both modes |
| `panel/draw.blood` | what the panel shows |
| `panel/drop.blood` | the drop, in dots and in characters |
| `main/apps.blood` | finding installed apps, and noticing that a folder changed |
| `main/clipstore.blood` | sealing and writing `clips.sealed`, and reading it back |
| `main/look.blood` | the window's glass, size and place, and loading the font |
| `main/native.blood`, `main/native/` | clipboard, frontmost app, launching, Finder, appearance, keeping the Mac awake and encryption through macOS |
| `main/main.blood` | hotkeys, window, clipboard watching, pictures, benchmarks |
| `assets/fonts/` | OpenMono and its licence |

`blood test` runs the tests. `build/Vein.app/Contents/MacOS/vein --bench-live` times the real panel.
`vein --shot FILE QUERY` draws the panel into a PNG, with your apps and made-up clips, and
`vein --shot-clips FILE QUERY` draws clipboard mode. `--light`, `--down N` (press Down N times) and
`--menu` (open the actions menu) go before either.

## Licence

Vein is under the [MIT License](LICENSE). Clips are set in
[OpenMono](https://github.com/anomalyco/openmono), which is part of the app. It is under the SIL
Open Font License 1.1, in [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt).
