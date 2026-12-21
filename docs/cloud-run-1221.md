# Cloud run 12-21: present, then built out

Branch `claude/ascendant-1221` (from `claude/ascendant-present-1221`). Not merged, no pull request.

## HANDOFF (kept current)

- **Playable now:** the merged game, F2 Playtest Notes, the march card and capital warnings below.
- **Done:** Part 0, Part 1, Part 2 item 1 (a) and (b).
- **Next:** Part 2 item 1 (c) why a likely win was lost, (d) tooltips, (e) Research and Magic nudge; then the land-share win, unused art,
  faction or maps.
- **Tools:** `tools/test_parallel.sh OUT [names]` (the suite in parts; run it in a worktree nobody edits), `tools/export_windows.py`.

### Start it on Windows (the message that could not be sent)

`send_message` to the coordinating session was refused ("elevated_session_untrusted_device"; nothing was sent). Its text:

1. `git fetch origin claude/ascendant-1221`, `git checkout claude/ascendant-1221`
2. once: `Godot_v4.5.1-stable_win64.exe --headless --path . --import`
3. `Godot_v4.5.1-stable_win64.exe --path .`, then Quick start. F2 on any screen writes a note.

As an exe instead (4.5.1 export templates installed): `python tools/export_windows.py path\to\Godot_v4.5.1-stable_win64_console.exe`,
then `build\windows\Ascendant.exe` (keep `Ascendant.pck` beside it). Afterwards `python tools/playtest/read.py <folder>` makes one page
from `%APPDATA%\Godot\app_userdata\Ascendant\playtest\<time>\`.

## For Alex (shortest first, each with my pick)

1. `playtest/BUGS.md` still lists A-006 as open. It was fixed before this run (52cafa2). Pick: mark it fixed (that folder isn't mine to edit).

## Part 0: is the combined branch sound?

- Compile check on the merge: 650 scripts, 0 failed. Full suite on the merge (106ce38): 232 files, 2553 passed, 1 failed.
- **No recorded game moved.** The byte gate, `main_records`, `m5_base_records` and the three-way records all pass as merged, so nothing was
  re-recorded.
- The one failure (`test_plates_steady`, a click during a camera glide) had been put down to load. It was a real bug: a press that met an
  army's plate did not stop the glide. Fixed, with a check that fails without the fix.
- A-006: no deferred lambdas left; the suite's logs hold 0 script errors.
- Windows build: exports, and the same pack ran on Linux. **Not checked: the .exe on real Windows, and Win+H dictation.**

## Part 1: Playtest Notes

F2 was free. See the README. A test plays three turns with and without notes: record, state and the computer's dice are equal.
Not tested: closing the window with its X button.

## Part 2

### 1. The newcomer's misses (round 16)

- **March card:** when rivals next door could also arrive and that isn't a likely win, the first line (red) is "Likely loss 0/24 if the
  Clans' ~4 come too"; the paragraph starts with it too. Forecast wording only, no rule changed.
- **Warning before they arrive:** "The Clans can reach Crownkeep in 2 turns", with about how many and your odds, at the turn start, in the
  Chronicle's Needs you and in the codex (`rules/threat_watch.gd`). Only what you can see counts. In four three-seat computer games
  7 of the 8 capitals that fell had been warned about first, one to eight turns ahead; the eighth (seed 2, the Candlewake) got only the
  same-turn danger line. (The commit message says "each capital": that was wrong.) About 2-4 notices a seat. A small sample.

## Art I'd want

(kept as I find gaps)
