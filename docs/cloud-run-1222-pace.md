# Cloud run 2026-12-22: the pace of play (lane PACE)

Branch `claude/ascendant-pace-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green), with the announce, province-defense
and commanders lanes merged in (see "Merged").

Alex, after a game as the Crown: "We're also going to, in general, lower the whole pace of play. I enjoy the faster premise. Like, I don't
want every game to be like 80 turns or whatever. But, granted, that was a stomp, but by turn 12, I basically had every single thing
researched minus the spells. By turn 15, everything was researched, and I was just shitting out armies."

## HANDOFF (kept current)

HANDOFF_BODY

## For Alex

Each is a choice, my pick, and how to undo it.

FOR_ALEX_BODY

## The baseline he felt (Quick, which is the game as it was)

120 games of three on Noonfork, seeds 1-120, every system on, the land win on, the computer at Normal in every seat, on a52f85e.
Rows: `docs/bench-1222/pace/quick/`. Tools: `tools/autoplay/pace_trace.gd` plays and writes a line a game, `pace_report.py` makes the tables.

- **Length:** median 25 turns; a quarter of games under 19, a quarter over 33, one at the 60-turn cap. **Decided** (the first turn from
  which the winner was never behind on land): median turn 16. **Ends:** by land 110, last one standing 9, turn cap 1.
- **Wins:** Crown 35.8%, Clans 25.8%, Candlewake 37.5%.
- **Research is 5 a turn for the capital and 1 for every other province**, and the whole tree was 215 points: the path 100, the spells 115.
  A winner has made 37 points by turn 5, 107 by turn 12, 139 by turn 15, 192 by turn 20.
- **Played path first, as he did, those points finish the path on turn 12** (Crown 12, Candlewake 12, Clans 14, the winner 12): his
  figure exactly. Everything is done on turn 22 (median, where it happens at all). His "15" needs a harder stomp than a computer
  manages: in the 31 fastest wins (19 turns or fewer) the winner has 150 of the 215 by turn 15.
- **As the computer plays it** (spells mixed in): first node turn 2, Oath 7-8, transformation 10-12, half the tree 11-13, the path
  18-21, everything 22-25. Only 45-63% of seats finish the tree; 70% of winners.
- **Gold:** the winner's income and army (at recruit prices): turn 5 41 / 176, turn 10 60 / 342, turn 12 68 / 445, turn 15 71 / 587,
  turn 20 74 / 822. From turn 3 the army grows by one income a turn: every coin becomes soldiers. A citadel's 8 recruits a turn never
  runs out.
- **First fight with a rival:** turn 13 (median). Turns 1-2 are fights with the Free Holds.
- **A "competent seat":** Normal with the aggressive temperament against two Normals, 48 games. It wins 56% instead of a third, its games
  run 23.5 turns, and its research lands on the same turns. No script here stomps like a person; the path-first reading is the proxy.

BASELINE_TABLE

## The target, and what the levers can reach

TARGET_BODY

## What was built

- **One table, `data/pace.gd`:** three presets, two levers.
  - *Research:* what a node costs, by its kind. Tier I nodes and tier I spells cost 10 at every pace, so the opening is the same.
  - *Recruits:* how many recruits a fort takes a turn, by its level.
- **A game carries its pace** (`GameState.pace`). No pace means Quick, so every save, replay, fixture and test from before plays its old
  numbers; only a game at another pace saves the key. A player's view carries it too (the computer plans from its view).
- **Everything that quotes a number reads the game's pace:** the research phase, the research and queue forecasts, the path and magic
  panels, the fort's recruit limit and its refusal, the computer's research ETA and its recruiting, and the Codex (`RulesCodex.paced`
  rewrites every phrase that quotes a research price or a fort's recruits; a new page, "Pace of play", lists the three).
- **New game screen:** one picker on the seed's row, "Pace: Standard", a line a preset in its tooltip. Quick start plays Standard.
  A rematch keeps the game's pace.
- **The computer:** off Quick it knows how many recruits its forts take, and when slots (not gold) are what it is short of it picks
  by what a recruit adds for its slot. At Quick it picks exactly as before (seeds 1-6 replay the baseline row for row).
- **Bench:** `ASCENDANT_PACE=quick|standard|long`. `tools/autoplay/bench.sh` plays Standard unless told; the raw tools (`three_way.gd`,
  `pairs.gd`, the tests) play Quick unless told, so nothing recorded moves.
- **Tests:** `tests/test_pace.gd` (12).

PRESET_TABLE

## The bench

BENCH_BODY

## Merged

MERGED_BODY

## Found on the way

- **A view that does not load.** In about 30 of the 120 baseline games the log has "FogRules.view_state: the view of X does not load:
  Province 'P' holds armies of its owner and of another faction, but no siege is recorded there", on a52f85e, before any change of
  mine. The game goes on (the simulator skips that seat's forecast for the turn). Not this lane's; whoever owns fog and sieges
  should look.
