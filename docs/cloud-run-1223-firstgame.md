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

## What was built

| what | where |
|---|---|
| Every word the guide says, the three boards and their steps | `data/first_game.gd` (one file: name, face, lines, pointer words, welcome, farewell, hints) |
| Which step is due, done, and what to point at (no nodes, tested) | `rules/guide_script.gd` |
| The starts | `rules/first_game_setup.gd`, on `data/maps/first_march.gd` (seven provinces, in no picker) |
| The card, the pointer, the farewell card, the first-time hints | `ui/guide/` |
| The hand that plays only what the guide points at, and takes the strip | `tools/qa/follow_guide.gd` |
| Tests | `tests/test_first_game_script.gd`, `tests/test_first_game_ui.gd` |

- **A step completes only by doing it.** `GuideScript.note` ticks every step the board, the orders and the last report satisfy, in any order;
  Skip leaves one out, Stop the guide leaves a "Guide me again" button. Nothing is on a timer.
- **A save goes on with the guide:** the game is known by its map, the guide's place is kept in the settings' `[first_game]`.
- **In a guided game only:** the Chronicle does not open by itself, End turn ends the turn (no Plan first), no capital card opens at the turn's
  start, the whole map is framed each turn, the Research "!" waits for its lesson, and the one-time notices stay down.
- **No rule, price or unit number changed.** The boards set what stands where, the rival's fort level and its capital's income.

## Changes outside the scenario (other lanes' files)

- `ui/cards/recruit_section.gd`: the hire buttons say how many units each commander leads ("45 gold · leads 6"); "Repeat last turn" said
  "1 lord_marshal"; and the list raised an error in a game with hired commanders on and forts off.
- `world3d/board_overlay.gd`: the button over a fort read "Storm at end of turn" before it was pressed, and all three of the first fresh players
  who saw it took it for an order already given. It now reads "Storm this turn instead?". The wording was yours (playtest note 13): `STORM_OFF`.
- `ui/title_screen.gd`: a "First game" button, with the menu's gaps 2 px tighter so it fits 1280x720.
