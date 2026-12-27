# Vein

A small, predictable app launcher for macOS, written in [Blood](https://github.com/anomalyco/blood).

```sh
./build.sh && open build/Vein.app
```

Press Option-Space, type, press Enter. Arrow keys move, Escape or clicking elsewhere closes, and
Cmd-Q in the panel quits Vein. To use Cmd-Space, free it in your other launcher first, then:

```sh
open build/Vein.app --args --hotkey cmd-space
```

**Order:** the app you taught it, then whole name, start of name, start of a word, initials (`vsc`),
part of the name, scattered letters. Ties go to the shorter name, then the alphabet. Picking the
same app twice in a row for the same text teaches it; it takes two different picks in a row to
replace it.

Picks are stored in `~/Library/Application Support/Vein/picks.tsv`. Delete the file to start over.
Vein makes no network requests.

| File | Holds |
|---|---|
| `rank.blood` | matching and order |
| `picks.blood` | learning and recent apps |
| `apps.blood` | finding installed apps |
| `panel.blood` | what the panel shows and what keys do |
| `main.blood` | hotkey, window, launching, benchmarks |

`blood test` runs the tests. `build/Vein.app/Contents/MacOS/vein --bench-live` times the real panel.
