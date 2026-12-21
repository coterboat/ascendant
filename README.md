# ascendant (working title)

A more approachable Dominions 6: deep simultaneous-turn strategy, huge depth, polished UI/UX, and no study-the-guide friction. Complex, but approachable. Godot 4.5.

Built by a bot studio with Alex as creative director and final QA. See `STUDIO.md`.

## play

From the repo root, with the local Godot on the Mac, or on the build box:

```sh
/Users/coterboat/Downloads/Godot.app/Contents/MacOS/Godot --path .
/home/box/playtester/godot/godot --path .
```

- **Title screen:** **Continue** (only when there is a save) picks up your latest save. **New game** sets up a game: by default you (Player 1) play against the computer at Normal, with every game system on (**Rulers**, **Paths**, **Forts & sieges**, **Magic**, **Fog of war** and **Independents**), so Start first opens the build screen where you pick your ruler and mandates. Each system is a tick box with a line of what it adds: untick any to play without it (Paths need Rulers and Magic needs Paths, so they tick and untick together), down to the basic game with none. A settings file from before the defaults changed gets one line saying so, once. **Load game** lists every save; a saved game loads with the systems it was started with. **Quick start** goes straight in: a random faction against the computer, every system on (your ruler gets its balanced build), a random seed. **Codex**, **Settings** (window or fullscreen, interface size 100% or 125%) and **Quit**. Player 1 is Vermilion with a circle emblem, Player 2 Cobalt with a square, whichever faction they pick.
- **Against the computer:** select an army, then click a neighboring province to move it; select your capital to recruit. Press **End turn**: the computer gives its orders from the same start-of-turn map without seeing yours, everything resolves at once, and the turn report (with what the computer was thinking) opens. Capture the enemy capital to win.
- **Hotseat:** on the new game screen, set Player 2 to **Human**. Both players share one computer: the map is covered between players until the next one presses **Ready**. **New game** on the victory screen sets up a rematch: same seats, players and systems, new seed.
- **Saving:** the game saves itself at the start of every turn (the last three autosaves are kept). **Menu** in the top bar (or Esc) has **Save game** (name it, or keep the date-and-time name), **Load game**, **Settings** and **Quit to title**. A save is the game as it stood when the turn began: orders you gave during the turn are not saved, and loading starts that turn again. A loaded hotseat game opens on the handoff cover. Saves live in Godot's user folder (`user://saves`, on a Mac `~/Library/Application Support/Godot/app_userdata/Ascendant/saves`); settings in `user://settings.cfg`.
- **Codex:** every rule in plain words. Open it with the **Codex** button (title screen or top bar), or jump to the rule behind any number: right-click it, or hover it and press **F1**. Esc closes it.

## running and checking the project

All commands run from the repo root. Each exits 0 on success and non-zero on failure.

First run after a fresh clone (builds the `.godot/` import and class cache):

```sh
/home/box/playtester/godot/godot --headless --path . --import
```

Run the tests (`tests/runner.gd` runs every `test_*` method in `tests/**/test_*.gd`; add `-- --only=test_save,test_m1` to run only the files whose names contain those texts). Tests save to a temporary folder, never to your real saves:

```sh
/home/box/playtester/godot/godot --headless --path . -s tests/runner.gd
```

Wall-clock performance checks (time budgets and overhead ratios, such as the biggest battle's recording overhead and its moments and hover budgets) are off by default, because a busy machine fails them at random and hides real failures. Those tests still do their work and check its results, and print `note: perf skipped (run with --perf): ...` with the time they measured. Turn the checks on with `-- --perf` (or `ASCENDANT_PERF=1`), on a quiet machine before a release or on the build box: each then prints `note: perf ok: ...` with its numbers, or fails with `perf: ...`. Under load they can fail without anything being wrong, so rerun on a quiet machine before trusting a perf failure. New timing tests use `best_ms()` and `assert_perf()` from `tests/test_case.gd`:

```sh
/home/box/playtester/godot/godot --headless --path . -s tests/runner.gd -- --perf
/home/box/playtester/godot/godot --headless --path . -s tests/runner.gd -- --perf --only=test_battle_log,test_battle_moments
```

Compile check (parses every project `.gd` file, skipping `.godot/` and other hidden or `.gdignore` folders):

```sh
/home/box/playtester/godot/godot --headless --path . -s tools/compile_check.gd
```

Headless boot of the main scene. Godot itself exits 0 even when a script fails to parse or errors at runtime, so use the wrapper: it runs `godot --headless --path . --quit-after 120`, shows the output, and exits non-zero if Godot exits non-zero, times out (60s), or prints any `ERROR` / `SCRIPT ERROR` line:

```sh
tools/boot_check.sh
```

Run it windowed to see the title screen:

```sh
/home/box/playtester/godot/godot --path .
```

Screenshot walk (look at what a player sees before calling a visual change done): a bot plays one seat against the computer on the real screens and saves a PNG at each step, plus `walk.md` with every order and report line. Windowed only; the options are in the script's header:

```sh
/home/box/playtester/godot/godot --path . --resolution 1600x900 -s res://tools/shots/play_shots.gd -- --out=/tmp/walk --defaults --fresh --every=4 --battles=3 --fast
```

`--defaults` plays the game a new player gets (every system on, the new game screen left as it ships) and `--fresh` uses no settings file, so the first-game guide shows; switch single systems on instead with `--rulers`, `--paths`, `--sieges`, `--fog`, `--magic`, `--independents`.

The whole suite in parallel parts, one process per test file (run it on a tree nobody is editing):

```sh
tools/test_parallel.sh /tmp/out                 # every file
tools/test_parallel.sh /tmp/out test_ai,siege   # only the files whose names contain one of these
```

The Windows build (`build/windows/Ascendant.exe` with `Ascendant.pck` beside it; needs Godot 4.5.1's export templates):

```sh
python tools/export_windows.py path/to/godot
```

Playtest Notes: while playing, **F2** on any screen keeps a picture and asks "What just happened?" (Enter saves, Esc throws it away). Notes and a light session log go to `user://playtest/<UTC start time>/` and nowhere else (on Windows `%APPDATA%\Godot\app_userdata\Ascendant\playtest\`). They never run headless or in a `-s` script run unless asked with `-- --playtest-notes`; `-- --no-playtest-notes` turns them off. To read the newest session as one page:

```sh
python tools/playtest/read.py
```

### layout

- `rules/`: pure game-rules code. No `Node`, scene, or UI dependencies, so it can be unit-tested and replayed from a seed.
- `ui/`: scenes and UI scripts. The main scene is `ui/title_screen.tscn`.
- `data/`: content definitions (factions, units, maps).
- `tests/`: tests. Add a `test_*.gd` file that `extends "res://tests/test_case.gd"` and give it `test_*` methods. A failed assertion or a script error fails the test.
- `tools/`: dev tools, including `compile_check.gd`.
