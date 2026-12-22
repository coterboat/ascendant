# Cloud run 12-21: present, then built out

Branch `claude/ascendant-1221` (from `claude/ascendant-present-1221`). Not merged, no pull request.

## HANDOFF (kept current)

- **Playable now:** the merged game with F2 Playtest Notes; warnings before you lose an army or your capital; games of three that end
  (win by land); a new map every game (New game, Map, New land for two or three); trees, houses and soldiers with their textures back.
- **Done:** Part 0, Part 1, Part 2 items 1, 2 (win by land on, guard off), 3, and generated maps from item 4.
- **Checked:** full suite on 5c4a78e: 240 files, 2603 passed, 3 failed. All three were tests that needed to know about the new work (the win by
  land's two announcements, the map maker's fixed capital names); fixed after it and those files rerun clean. Compile check: 666 scripts, 0 failed.
- **Next:** the Clans in games of three (needs unit numbers, so Alex's call).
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
2. **Look at the game once on your PC and tell me the forests are green.** They were flat white here, and I can't see your graphics card.
   Pick: nothing to do if they are.
3. **Win by land in games of three** (hold two thirds of the provinces for two turns). A new rule, so yours. A box on the new game screen,
   ticked for games of three. Games end 6 to 9 turns sooner; the Clans, already weakest, slip from 23% to 19% of wins. Pick: keep it ticked,
   and give the Clans a lift in games of three (unit numbers, so your call).
4. **The capital guard** (the computer keeps a garrison home). Behind `AIPlayer.guard`, off. Pick: leave it off; it hands seat 2 48% of games.
5. **Eleven Candlewake pictures cut from concept art you marked Good** wait in the Review Table (`review/cw_from_canon`: six portraits, five
   codex pictures). Your 10-6 call was no in-game art for that faction until its look is locked, so nothing is installed. Pick: judge
   ASC-CW-BASE first, then these.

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

- **Why a likely win was lost:** the battle's why panel names what the forecast had not counted (who else came, more fighters than seen).
- **Tooltips:** they keep clear of the toolbar and of the plates, from the mouse and the keyboard.
- **Research and Magic:** the first-game guide has a Research step in games with paths, and says spells cast themselves in battle.

### 2. A way to end stand-offs: win by land

Hold two thirds of the provinces (12 of Noonfork's 18) at the end of two turns running and you win. The first turn end starts a count
everyone sees: a line under the rivals at the top right, a notice, the report, the Chronicle, the Standings. The computer goes for it, and
turns on a rival about to manage it (in a staged game the Candlewake struck the leader the same turn). Games of three only; saves and two-seat games are
unchanged. `rules/land_win.gd`.

60 computer games on the same seeds (1-60), Noonfork:

| | median turns | longest | Crown / Clans / Candlewake | seats 1/2/3 | draws, unfinished |
|---|---|---|---|---|---|
| off | 31 | 59 | 41.7 / 23.3 / 33.3 | 37 / 30 / 32 | 1, 0 |
| **win by land** | **22** | 52 | 41.7 / 20.0 / 36.7 | 27 / 37 / 35 | 1, 0 |
| win by land, capital guard | 27 | 57 | 40.0 / 30.0 / 28.3 | 28 / **48** / 22 | 0, 1 |

**Set: win by land on, guard off.** The guard helps the Clans but hands seat 2 nearly half the games and gives back five of the nine turns.
(Checked: with the rule off, games match this branch's starting commit; seeds 2, 4, 7 and 9 replayed there came out the same.)
Rows: `docs/bench-1221/`.

On fresh seeds (61-120), off against on: median 27 and 21 turns, longest 49 and 37, draws 2 and 0; Crown / Clans / Candlewake 36.7 / 23.3 / 36.7
and 38.3 / 18.3 / 43.3 (the Candlewake 1.3 points over the band).

**The cost, over all 120 games:** the Clans go from 23% of wins to 19%, the Candlewake from 35% to 40%, the Crown stays near 40%. The rule
shortens games and doesn't cure the Clans; on new lands with the rule on they win 30%. 108 of the 120 were won by land.

Proposed words for the design page (yours to paste): "In a game of three, a faction that holds two thirds of the provinces at the end of two
turns in a row wins. The first turn end is announced to everyone."

### 3. Accepted art no screen used

- The Crown's and Clans' unit and stronghold pictures now stand on nine codex pages (eight unit traits, Capital).
- Every other installed picture is in use but `assets/ui/title_plaque.webp`; the title looks better without it.
- The Candlewake cuts: For Alex 5.

### 4. Generated maps (not the next faction)

Factions 3-6 are held by the 10-6 call, so a new one would be letters on cards. A new map every game is worth more now.

- `data/map_gen.gd`: one part of a land is made from the seed and repeated, mirrored for two players or turned by thirds for three. Same
  terrain, forts, gold and roads for every seat; rival capitals 5 or 6 moves apart; 14-16 provinces for two, 18-21 for three.
- The new game screen draws the land before you start, and New seed makes another. The default is still the Twin Isle.
- Balance on a new land each game. Three players, with the land win, 60 games: Crown 35 / Clans 30 / Candlewake 35, seats 37 / 40 / 23
  (seat 3 is 2 points under the band), median 25, no draws. Two players, 180 games: Crown-Clans 47%, Clans-Candlewake 52%, **Crown-Candlewake
  63%** (band 40-60, a slight miss; 42% on the usual map).
- **Careful:** a save keeps only the land's id. Changing what the generator makes would move saved games; a test pins one land of each kind.

### Found on the way: white forests

Close-up trees were flat white and soldiers one flat colour. Instanced models without instance colours handed the shader a colour of zero,
which it reads as "paint in the player's colour". Fixed at the source for all fifteen kinds, with a test. It was already there on
12-17 (that run's shots show it). Before and after: `docs/cloud-run-1221-shots/01_white_trees_before_after.jpg`. Whether Windows showed it: unknown.

### Newcomer round 17 (a model's playtest)

Eight of its eleven findings fixed, two of them serious (a turn that couldn't be ended, a tooltip stuck on the map), and one button now sends a whole stack. `docs/newcomer/round17.md`.

## Art I'd want

- The Candlewake: portraits, codex pictures and map figures, once their look is locked.
- A picture for the win-by-land codex page and its victory screen.
