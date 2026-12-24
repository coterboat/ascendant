# Cloud run 2026-12-23/24: the first game (lane FIRST GAME)

Branch `claude/ascendant-firstgame-1223`, from the play branch `claude/ascendant-play-1222` at 558776e.

## For Alex

WIP: filled in at the end of the lane.

## What existed already (looked for first)

1. No tutorial and no scenario: every game was a full game on a full map.
2. `ui/first_game_guide.gd`, "First game guide": a checklist card on turn 1 of the first game only (March, Recruit, Research, Check the
   Plan, Seal), ticked by the player's own orders, with a line for fog and a folded "Also on" row for the other systems.
3. The tray's one line at the bottom ("March: click an army, then March on its card..."): the help line of the brief.
4. The "?" button: every key and mouse binding (`ui/controls_help.gd`).
5. The Codex, searchable, with a "How to play" page; every number links to its page (right-click or F1).
6. One-time notices kept in the settings' `[hints]`: fog, the first battle's "Watch it", the Candlewake's first-turn card
   (`ui/wick_primer.gd`), the first contact with them (`ui/foe_primer.gd`), research going on by itself, "skip playbacks?".
7. Review before sealing: in a first game End turn opens the Chronicle's Plan first (`ui/chronicle/plan_hud.gd`).
8. Warnings that are not one-time: the war horn, a capital under siege, threats two or three turns off, provinces lost.
9. The announcement panels (`ui/herald/`): centred, one at a time.
10. A play kit for fresh testers: `tools/qa/play/` (a virtual display, clicks, screenshots) and a newcomer's brief.

Built on: the settings' hints, the announcement panel (the welcome), the notice (the first-time hints), the Table's "guide" place, and the
play kit. The old turn-1 card still shows in a first full game of someone who has not played the guided one.
