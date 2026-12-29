This is a Blood workspace of three packages (`workspace.blood`, one `package.blood` each: `panel`, `main`, `dev`).
Run `./scripts/bootstrap.sh` once to install the pinned Blood toolchain (`scripts/toolchain.sh`), fetch dependencies, and create a local code-signing cert.
Run `./scripts/dev.sh` for an isolated dev app (`build/Vein Dev.app`, `~/.vein-dev`, `.blood/hot-store`) that rebuilds and restarts on edits.
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `./scripts/store.sh check`, `./scripts/store.sh test`, and `./scripts/store.sh lint` from the root after edits (all auto-sync disk). `store.sh` also wraps `callers`, `show`, `tests`, `dead`, and `status`.

## Where code goes

- `panel/`: state, drawing, keys, ranking, picks, clips. No system access and no clock; time and data are passed in.
- `main/`: hotkeys, window, files, clipboard, launching. Depends on `panel/`, never the other way.
- Raw native calls (`NativeSys.x`) only in `main/native.blood`; elsewhere use its wrappers.

For a side effect, the panel sets a field on `panel.State` (`launch`, `copy`, `dirty`) and the loop in `main/main.blood` acts on it.

`caps` in each `package.blood` and `main/boundary_tests.blood` enforce this. Don't loosen them to make a change pass.
When a correction would apply again, add a rule with its fix to `main/boundary_tests.blood` instead of a line here.

## See it work

After `./build.sh`, `build/Vein.app/Contents/MacOS/vein` takes:

- `--shot FILE QUERY`: app mode as a PNG, with made-up clips
- `--shot-clips FILE QUERY`: clipboard mode as a PNG, from made-up entries
- `--light`, `--down N` and `--menu` before either: light appearance, N presses of Down, the actions menu open
- `--bench`: timings without a window
