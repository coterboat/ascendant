# Cloud run 2026-12-23/24: the first game (lane FIRST GAME)

Branch `claude/ascendant-firstgame-1223`, from the play branch `claude/ascendant-play-1222` at 558776e.

## For Alex

1. **Play it: title screen, "First game".** You are the Crown on a seven-province map against one weak Clans rival. The Herald asks for one thing
   at a time and a ring points at it. The picture: `cloud-run-1223-firstgame-shots/strip_first_game.jpg` (every step, in order).
2. **It is shorter than you asked.** You asked for 10 to 12 turns. The five fresh players who played it won on turns 7, 6, 8, 6 and 7, and a scripted
   hand that only does what the guide points at wins on turn 8 or 9. To make it longer, raise the rival's income (`"incomes": {"fangridge": 5}`
   in `data/first_game.gd`): at 7 the scripted hand (an earlier, clumsier script) lost one game of three. I left it at 5 because a lost first game is worse than a short one.
   How long it takes a person in minutes was not measured.
3. **The voice is "The Herald".** Its name, its face and every word are in one file, `data/first_game.gd`, to change as you like.
4. **Two follow-ons,** on the New game screen's title row and on the farewell card: the Clans' first hunt and the Candlewake's first vigil, 5 and 6
   turns for the scripted hand. Two fresh players each. The last Clans player still won on turn 3, so its garrison went up once more after that.
5. **First-time hints in normal games:** too many units for a leader, an army nobody leads, the first wounded army, research finished with nothing
   queued. Settings, Help, "First-time hints" turns these and every other one-time hint off.
6. **The hints were tried in a normal game** by a fresh player who skipped the lesson and won on turn 11: useful, never in the way. One was wrong
   (it said nobody led an army the ruler was leading) and is fixed. What did get in their way is the older pile of notices on a bad turn (below).
7. **I changed one of your wordings:** the button over a fort, from "Storm at end of turn" to "Storm this turn instead?" (why: below).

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

## The fresh players

Each was a new agent told nothing about the game, with a mouse, a keyboard and screenshots of the real window (`tools/qa/play/`), and told not
to read any file. They are not people: they read faster and follow better than a person would. All six won.

| round | lesson | won on turn | what stopped or misled them | what changed |
|---|---|---|---|---|
| 1 | First game | 7 | The guide had them hire a Banneret, who leads 4, as many as nobody does: "feels like the tutorial tricked me". It pointed at a commander left alone, at the capital's last garrison, and at an army that could not get there. "Why?" opened a Codex page that did not say why | A Knight Captain; "leads N" on the hire buttons; the strongest army is pointed at first and the last garrison never; Why? answers on the card; the tags stand beside the card, not over its words |
| 2 | First game | 6 | "Click your capital" with an army selected ordered that army to march there. "Storm at end of turn" read as an order given | The click the guide asks for never marches an army; "Storm this turn instead?"; the rival made harder |
| 2 | Clans | 3 | The camera stayed zoomed on the last fight; too easy; storming never mentioned | The whole map each turn; a harder garrison; the siege step names the storm |
| 3 | First game | 8, after a turn of siege | "Press Recruit" pointed at a list already open, so pressing it shut the list; their capital stood empty and nothing said so; the guide missed a storm the fort's own button called 24/24 | An open list is never pointed at; the capital is watched every turn; the storm is advised on the game's own forecast, with the armies marching in |
| 3 | Candlewake | 3 | The old five-rule card opened over the lesson; the guided merge went one unit over the leader's limit; too easy | The card stays down in a lesson; the host fits its leader; a harder garrison |
| 4 | First game | 6 | A ring sat on the Ruler while the army it meant was folded behind "+2"; the guide still said to storm after the storm was ordered; the pointer drew over the Rulers window | The ring goes to the "+2" with its own words; both others fixed; a step on what the ruler is for, which every player had asked |
| 5 | First game | 7 | The map still moved while they aimed; "no march and it mends" was not the whole truth; the Herald went on repeating himself once both armies were sent; he never thought of bringing the ruler to the siege | The map is framed at once; the resting rule told as it is; he falls quiet; he sends for the ruler. The ruler step, the storm button and the siege were all seen, and used |
| 5 | Clans | 3 | "Its wounds close at once" (a tenth of them do); with both packs sent and the odds at 24/24 the Herald talked about gold; still too easy | True numbers; the storm is told the moment the forecast is good; both packs are asked for; two more soldiers in the garrison |
| 5 | Candlewake | 6 | The merge threw a flame away; "wait and it dims" in a fort where it doesn't; the guide never asked for the ruler once the army was ordered; "Press March" hung on "Cancel muster"; their camp stood at 6 of 24 against a sally and nobody said so | Both hosts start at one flame; the line depends on where they stand; the ruler is asked for; the ring alone where another button is in the way; a warning when the garrison would beat the camp |
| 5 | A normal game, hints on | 11 | "Nobody leads them" about an army the ruler led; "Nothing left to research" beside a top bar that said "auto" | Both fixed; "Wounded" now says where the army is, and that the fallen are gone |

All ten players (nine in a lesson, one in a normal game) were asked whether they would now start a full game: every one said yes.

All three who played the first game before the last change also said: "your land is red" while the banner is blue. The Crown now sits in the
second seat, whose colour is blue.

**What several said that this lane did not change** (none of it is the scenario's):

- Mandates and Oaths, "kept" in the two follow-ons, the Wake, and what a flame of 0 does.
- On a bad turn of a normal game, three announcements, a merged notice taller than the screen and the Chronicle all come at once
  (`cloud-run-1223-firstgame-shots/for-players-lane/5_notices_run_off_the_screen.jpg`).
- The hover forecast leaves out the ruler who then marches along by himself: "close 15/24" became "likely win" after the click. It put the player off two good attacks.
- "Bring the other army" turns into "Storm now" on the same spot the turn after; one storm at 0/24 was ordered that way.
- The card of a captured fort drew "Recruits from turn 3 / Fort panel" twice.
- The province tooltip is too big: it covers the very province they are told to click. All five of rounds 1 to 3.
- A right-click on the map opens the Codex full screen; two players tried it to march, "like every strategy game".
- After Storm is ticked, the army card still says "besiege". Four players.
- The wax seal and ribbon of the faction looks cover words in tooltips and panels. Four players.
- "Nothing is queued behind it" in the research panel's announcement while the top bar shows the next research on "auto". All five.
- Ticks on provinces an army can't reach this turn are never explained.
- The Candlewake player's forecast said "no fighter falls" and one fell, on two turns. The forecast was read before the ruler was added.
- One player saw the gold line stay at 48 after buying a Siege Ram for 18. Not looked into.

## Not done, or not known

- **The changes made after round 5 have not been seen by a fresh player,** only by the scripted hand, the tests and pictures.
- Nobody chose a siege over a storm in the first game; the Candlewake player camped for two turns.
- At 1280x720 only the title and the opening were looked at (the window scales whole). At 125% interface size the first game's opening six steps, the follow-ons' openings and the
  four hints (`cloud-run-1223-firstgame-shots/hints_at_125.jpg`, set up by a script) were looked at and fit. Not looked at: 125% later in a game, sound.

## Suite

- Whole suite on 9d1cb89c, with the play branch's ending lane merged in (after it only `tools/qa/follow_guide.gd` and this file changed):
  **3004 passed, 0 failed, 277 files**; compile check 785 scripts, 0 failed. The scripted hand wins all three lessons there with every step
  done, and the farewell card comes up after the last turn has played.
- Before that merge, 800ce5a6: 2981 passed, 0 failed, 276 files.
- The first hand-over, cb959a6c: 2980 passed, 0 failed, 276 files.
- An earlier whole run, before round 3's fixes: 2976 passed, 3 failed, all three this lane's: the faction audit wanted the new files marked
  (two tests), and the title's button order (one).
