# Cloud run 2026-12-22: the land win and the capital guard (lane LAND-WIN)

Branch `claude/ascendant-landwin-1222`, now **`claude/ascendant-1221` (2fcadc0) plus four commits**. This lane first built its own land win
from the older 12-17 branch, not knowing 1221 already had one. That version was finished and pushed (1f8a19e, suite 2,552 passed) and then
dropped in favour of 1221's. Only what 1221 lacked was carried over.

## Pictures

| file (`docs/cloud-run-1222-shots/`) | what it shows | what is still wrong |
|---|---|---|
| `last-turn-side-by-side.jpg` | the same turn of the same game without the rule and with it: the last turn to stop a rival | with the Chronicle open, the line under the rivals pushes their plaque over four toolbar buttons (1221's layout, not touched) |
| `first-warning-and-results.jpg` | the new "close" notice two turns earlier, and the results screen | the results headline says "Aurel Crown wins", not that it was by land; the paragraph under it does |
| `your-own-hold.jpg` | your own last turn to hold on, naming which of your provinces a rival could march on | says who is near, not how likely each is to fall |
| `four-cells.png` | 1221's computer against this lane's, guard off and on, 120 games each | the Clans' 25.8% is one win over the floor |
| `newcomer-hold-and-win.jpg` | a fresh player's own screens: a hold lost on turn 14, a win by land on turn 27 | played on the old line, before the notice named exposed land |
| `old-line-four-cells.png` | neither change, guard only, land win only, both | measured on the old line; the pair replays identically on this one |

## HANDOFF (kept current)

**State:** done and pushed, nothing running. **Suite on the merged tree: 2,617 passed, 0 failed (242 files);** compile check 670 scripts, 0
failed. Only this log and the pictures changed after it.

| commit on top of 1221 | what | to undo |
|---|---|---|
| "The land win's notice comes when someone gets close..." | screens only: a "close" notice, where to act, How to play corrected | revert it |
| "A second way for the computer to play..." and "The computer plays the race..." | `ai/ai_land.gd`, then switched on | `AIPlayer.land_play = ""` |
| "The capital guard is on in games of three" | the guard, in games of three only | `AIPlayer.guard = ""` |

The land win itself is 1221's, switched by the "Win by land" box on the new game screen (`NewGameScreen.LAND_WIN_DEFAULT`).

**Next, if picked up:** Alex's calls below; a real lift for the Clans; a fresh player who *faces* a rival's land win.

## For Alex

1. **The guard is on in games of three, off in games of two.** You said yes to the guard. In games of three it halves the capitals lost
   cheaply. In games of two the Crown fell to 33% against the Candlewake (42% without) and five of 60 games stalled, so I left it out
   there. **My pick: leave it so.** To have it everywhere: `AIPlayer.guard_seats = 2`.
2. **Winning by land is now the usual ending:** 110 of 120 computer games of three, and in 61 of them nobody had been put out. **My pick:
   play one before deciding whether that is too common.** The numbers are at the top of `rules/land_win.gd`.
3. **The Clans** are at 25.8% in games of three, one win over the floor. 1221 had them at 19.2% with the land win. Better, not cured.
4. **Harvest, in five lines, so you can decide whether to delete it.**
   - Harvest is the Candlewake ruler power that raises dead fighters after a won battle: 1 or 2 of them today, as your design says.
   - The alternate set raised it to 8 or 9 (3 from a Free Hold), and made the Candlewake computer spend less on recruits to match.
   - It was proposed because a balance target says Harvest should be 10-20% of their fighters, and it is only 4%.
   - Measured, it reached 14%, but the Clans fell to 18% in games of three.
   - On this branch it is not in the game, only a patch file: `docs/tickets-1217/07-harvest-trial-switch-ticket-12.patch`.

## Side by side: 1221 and this lane

| | 1221 | this lane's first version | now |
|---|---|---|---|
| **Rule** | | | |
| threshold, hold | two thirds rounded up (12 of 18), 2 turn ends running | the same | 1221's |
| games | three seats only | three seats only | 1221's |
| what counts | owning the province when the turn ends, counted last | the same | 1221's |
| chosen by | a box on the new game screen, ticked | on for every game of three | 1221's box |
| saves | a flag and the count; the numbers are constants in `rules/land_win.gd` | also stored the numbers in each game | 1221's, so changing the numbers later would move games already saved |
| **Who is told, and when** | | | |
| two provinces short | a line under the rivals | a notice, a Chronicle card and a count | line **and notice** |
| holding it | notice, Chronicle, report, Standings, the line in red | the same, with the war horn and which land to hit | 1221's **plus** the horn, their land you can reach, and your own land that is exposed |
| How to play | "You win by capturing the enemy capital" | corrected | **corrected** |
| **Computer** | | | |
| plays for it | yes: goes for land from 4 short | yes: the same, the main army too | this lane's |
| defends its own hold | no | yes: stands on the threatened land it needs | **yes** |
| stops a rival's last turn | yes: any army next door marches in | yes: first of all, as many provinces as must fall, the garrison last, and nothing calls them back | this lane's |
| **Guard** | patch 06, off | patch 06, on in every game | on in games of three |

## The bench

The same seeds and harness in every column (`three_way.gd`, Noonfork, every system on, the computer at Normal). With this
lane's play switched off, the tree replays 1221's saved rows (seeds 1-5 checked, winners, lengths and capital falls), so 1221's own rows
from `docs/bench-1221` stand for it. With the play and the guard on, all 120 games end as they did on this lane's first version, so the two
rules are the same in play as well as on paper. Its only harness difference: 1221 did not count holds and breaks.

| 120 games of three, seeds 1-120, land win on | 1221 as it was | 1221 + guard | this play | **this play + guard** |
|---|---|---|---|---|
| wins Crown / Clans / CW (25-42%) | 40.0 / **19.2** / 40.0 | **42.5** / 25.0 / 30.0 | 36.7 / 25.0 / 38.3 | 35.8 / 25.8 / 37.5 |
| wins by seat 1 / 2 / 3 (25-42%) | 27.5 / 35.0 / 36.7 | 30.8 / 39.2 / 27.5 | 29.2 / 39.2 / 31.7 | 30.8 / 38.3 / 30.0 |
| draws / stalls at turn 60 | 1 / 0 | 0 / 3 | 0 / 0 | 0 / 1 |
| median length; games over 40 turns | 22; 4 | 26; 17 | 21; 3 | 25; 18 |
| games with a cheap capital fall | 51 | 29 | 53 | 27 |
| won by land (with nobody out) | 108 (30) | 109 (54) | 109 (31) | 110 (61) |

| each seed set on its own | 1221 as it was | 1221 + guard | this play | **this play + guard** |
|---|---|---|---|---|
| 1-60: Crown / Clans / CW | 41.7 / **20.0** / 36.7 | 40.0 / 30.0 / 28.3 | 40.0 / **23.3** / 36.7 | 35.0 / 28.3 / 36.7 |
| 1-60: seats | 26.7 / 36.7 / 35.0 | 28.3 / **48.3** / **21.7** | 31.7 / 38.3 / 30.0 | 30.0 / 38.3 / 31.7 |
| 61-120: Crown / Clans / CW | 38.3 / **18.3** / **43.3** | **45.0** / **20.0** / 31.7 | 33.3 / 26.7 / 40.0 | 36.7 / **23.3** / 38.3 |
| 61-120: seats | 28.3 / 33.3 / 38.3 | 33.3 / 30.0 / 33.3 | 26.7 / 40.0 / 33.3 | 31.7 / 38.3 / 28.3 |

![the four cells](cloud-run-1222-shots/four-cells.png)

| two seats, seeds 1-30, both orders (measured on the old line) | guard off | guard on |
|---|---|---|
| Crown - Clans (40-60%) | Crown 53%; median 20; 1 stall | Crown 49%; 23; 1 |
| Crown - CW | Crown 42%; 22; 0 | Crown **33%**; 24; 5 |
| Clans - CW | Clans **37%**; 20; 3 | Clans 41%; 23; 2 |

**Read.**

- **1221 left the guard off because seat 2 won 48%.** That was those 60 seeds: on the fresh ones seat 2 won 30%.
- **This play is worth having on its own.** It gives the Clans back most of what the land win took from them (19.2 to 25.0%) and puts every
  faction and seat in band. One faction's share moves about 4 points by chance on 120 games, so the gain is likely, not certain.
- **The guard then buys one thing: half as many capitals walked into** (53 games to 27). It costs four turns of median length, more long
  games (3 to 18 over 40 turns) and one stall. Win shares don't move.
- A hold can be broken: 68 of 180 were, with both on.
- Nothing was tuned: this is the first version of the play that was benched, on both seed sets.

## The fresh-eyed player

An agent that had read no code played the Crown through the real window (`docs/newcomer/round18.md`), on this lane's first version. It **won
by land on turn 27**, understood why the game ended and expected it, having learned both ways to win from the new game screen. It also held
13 provinces on turn 14 and lost eight in two turns. Its complaints about winning by land are what the screens commit answers: the notice
never said where land was exposed, and How to play named only one way to win.

Outside this lane: a click to read a province marched the selected army there (turns 19 and 20), and an army's plate floated over the wrong
province (turn 25). It also hit the missing seal in the Plan and wanted one order for a whole stack; 1221 had already fixed both.

## Design amendments (text to paste; nothing in `design/` was edited)

**`design/GAME_BRIEF.md`, core loop step 5.** Replace "You win by holding enough **ascension sites** (victory provinces) or by eliminating
rivals." with:

> You win a game of two by taking the enemy capital. In a game of three you win by being the last faction standing (a faction whose
> capital falls is out) or, where Win by land is ticked, by owning two thirds of the map's provinces, rounded up, at the end of two turns
> in a row. Everyone is told when a faction comes within two provinces of that, and again on the last turn it can be stopped.

**`design/MILESTONES.md`, under "Win condition: capture the enemy capital."**

> Games of three (12-22): the last faction standing, or two thirds of the land at the end of two turns in a row (12 of Noonfork's 18).
> Games of two are unchanged.

**`design/M2_RULER.md` §5.3**, after "both falling in the same turn is a draw":

> That is a game of two. In a game of three a fallen capital puts its faction out, and a faction can also win by land. A ruler's death
> never ends any game.

## Not verified

- The toolbar overlap in the first picture is for the UI lane.
- No person has played this. The fresh player's game was on the old line, and it never faced a rival's land win.
- The two-seat cells were not replayed on 1221. Its recorded two-seat games still replay unchanged with the guard off there.
- This play was not benched on 1221's generated maps, nor with the computer on Easy.
- Hotseat: the notice is built per seat; no hotseat game was played through a land win.
- One rules oddity on the old line (guard only, seed 78, turn 31): Ravenhold held only Candlewake armies but belonged to the Clans. No rule
  of this lane was in play there; not traced.
- The guard calls armies home even from attacks they would surely win. That is the guard as measured.

**Box:** the setup script had worked: Godot 4.5.1 and xvfb were both there. A bench, the suite and screenshots at once overload four cores.
