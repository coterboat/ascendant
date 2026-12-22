# Cloud run 2026-12-22: the land win, and the capital guard on (lane LAND-WIN)

Branch `claude/ascendant-landwin-1222`, from `claude/ascendant-ai-1217` (c5422b6). Alex answered last week's three calls on 12-22:
the land win yes, the capital guard yes, Harvest no. Linux container, 4 cores, Godot 4.5.1.

## Pictures

| file (`docs/cloud-run-1222-shots/`) | what it shows | what is still wrong |
|---|---|---|
| `last-turn-side-by-side.jpg` | the same turn of the same game without the rule and with it: the last turn to stop a rival | the rivals' plaque covers the end of the ruler's name once the warning opens the Chronicle |
| `first-warning-and-results.jpg` | the first warning two turns earlier, and the results screen | the Standings count has older wording; the results' second line nearly fills its width |
| `standings.jpg` | the Standings panel on that last turn | long: it fills most of the height |
| `newcomer-hold-and-win.jpg` | the fresh player's own screens: holding on turn 14 (and losing it), holding on turn 27, the win | the notices are from before the wording fixes: they don't yet name the threatened land |
| `four-cells.png` | the four-cell table as a chart | the Clans' 25.8% is inside chance of the 23.3% before |

## HANDOFF (kept current)

**State:** done, pushed, nothing running. Both changes are in and on. Each is its own commit with its switch:

| commit | what | switch |
|---|---|---|
| a14fa42 | the land win: rule, numbers, saves, everything on screen | `LandWinData.ON` in `data/land_win.gd` |
| 0b10abb | the computer plays for it and against it; bench tools | nothing runs without the rule |
| 09aba27 | the capital guard on | `AIPlayer.guard` in `ai/ai_player.gd` |
| 5d24320 and the one after it | screen wording after the first shots and the fresh player | - |

**Suite:** 2,552 passed, 0 failed (229 files); compile check 647 scripts, 0 failed.

**Next, if picked up:** Alex's answer on the guard in games of two (For Alex 1). A lever for the Clans is still open. The screens list
under "The fresh-eyed player" belongs to the UI lane.

## For Alex

1. **Guard in games of two: keep or drop?** You said guard on, so it is on everywhere. In games of three, with the land win, it is a clear
   gain. In games of two it costs: the Crown win 33% against the Candlewake (42% without it) and 5 of 60 of those games stall. It helps
   the Clans there (37% to 41%). **My pick: guard only in games of three.** It is a small change; I didn't make it without you.
2. **Is winning by land meant to be the usual ending?** It now ends 110 of 120 computer games of three, more than half of them before anyone is
   out. If you want it rarer, the lever is one number (`SHARE` or `HOLD` in `data/land_win.gd`). **My pick: play one and see first.**
3. **The Clans** win 25.8% of games of three (23.3% before). That is luck-sized, not a fix.
4. **To drop either change:** `LandWinData.ON = false` in `data/land_win.gd`, or `AIPlayer.guard = ""` in `ai/ai_player.gd`. Each is its
   own commit too. Dropping the guard also means re-recording the computer's fixture games.
5. **Harvest, in five lines, so you can decide whether to delete it.**
   - Harvest is the Candlewake ruler power that raises dead fighters after a won battle: 1 or 2 of them today, as your design says.
   - The alternate set raised it to 8 or 9 (3 from a Free Hold), and made the Candlewake computer spend less on recruits to match.
   - It was proposed because a balance target says Harvest should be 10-20% of their fighters, and it is only 4%.
   - Measured, it reached 14%, but the Clans fell to 18% in games of three.
   - It is **not in the game**, not even as a switch: it is only a patch file, `docs/tickets-1217/07-harvest-trial-switch-ticket-12.patch`.
     Deleting that file deletes the idea; leaving it changes nothing.

## The design, and why

**The rule.** In a game of three, a faction that owns two thirds of the map's provinces at the end of two turns running wins, even while
rivals still stand. On Noonfork that is 12 of 18. The last faction standing still wins as before.

| question | answer | why |
|---|---|---|
| Threshold | a share, 2/3 of the map's provinces rounded up (`LandWinData.SHARE`) | 12 of 18 on Noonfork and it scales to any map: 10 of 15, 11 of 16, 14 of 20. It is always more than half, so two factions can't both hold it and a draw by land can't happen. |
| Hold | 2 turn ends running (`HOLD`) | the log's pick. Everyone sees it held once and has exactly one turn of orders to break it. |
| What counts as held | owning the province when the turn ends, after captures, sieges and eliminations | it is the colour on the map and the number already in the Standings. A besieged fort counts for its owner until it falls. Free Holds and empty land count for nobody, and the share is always of the whole map, so an elimination doesn't lower the bar. |
| Order in the turn | a new last phase, `land`, after `elimination` | a capital that falls the same turn goes first: a faction put out can't win by land that turn, and if one faction is left it wins as the last standing. |
| Breaking it | drop below the share at any turn end and the count starts from nothing | one rule to remember. The warning says how many provinces must fall. |
| Games of two | never (`MIN_FACTIONS` 3) | confirmed in code and by test: a two-seat game doesn't carry the rule even with 16 of 18 provinces in one hand. It ends on the capital, as always, and saves byte for byte as it did. A game of three with one faction out keeps the rule: that is where most stalls were. |
| Fog | the race is public | who owns a province was never hidden. |
| Hotseat | every seat gets its own words at its own turn | the notice, card and count are built for the viewer; nothing private is in them. |
| Saves | each game carries its own numbers (`GameState.land_win`: need, hold, near, by, since) | an older save of three has no such key and plays on by the rules it began with (tested, and the three recorded games from before still replay byte for byte). Changing the numbers later never changes a game already started. |

**What the player is told, and when**

| when | what |
|---|---|
| before the game | the new game screen's line about games of three, the first-game guide's goal line, codex page "Winning by land" |
| always | the Standings button on the rivals' plaque shows the leader's count: "You: 7 of 12", or "Clans 7, you 5 of 12" when someone leads you |
| a rival (or you) reaches 10 of 18 (`NEAR`: two short) | a notice at the start of your turn, a Chronicle card, and the Standings count turns gold: "Clans: 10 of 12" |
| a rival holds 12: the turn before it wins | a notice titled "Stop the Clans now" with the war horn: how many provinces must fall this turn, and which of theirs your armies can reach. A "needs you" card in the Chronicle, and the count turns red: "Clans: last turn" |
| you hold 12 | "Hold on and you win", with how many provinces you can still lose and which of yours a rival army you can see could march on |
| the hold is broken | a Chronicle card and a line in the turn report |
| the end | "Aurel Crown wins by land" on the results screen, with the turns it was held |

How early the warning is, read from last week's 60 traced games (nobody was playing for land in them): of 85 times a faction reached 12,
81 had been at 10 or more for at least one turn end before. At 11 it would have been 56 of 85, and at 9 all 85 but with more false alarms.

**How the computer plays it** (`ai/ai_land.gd`; nothing of it runs in a game without the rule):

- *Against it.* When a rival wins at the end of this turn, breaking its hold comes before everything: armies march on as many of its
  provinces as must fall and one more if they can, the surest first, the capital's garrison last (Easy keeps its garrison home), and the
  capital's cover doesn't call them back. A rival that is only close counts as two moves nearer when the main army picks whom to march
  on (three once it holds the share), and its land is worth more to take.
- *For it.* From four provinces short, land is worth more, the main army may turn aside for it, and an army with nothing to take next
  door walks to the nearest province it can take instead of massing. Holding the share, armies first stand on the threatened provinces
  the win needs.

**The capital guard** is last week's patch 06 as it was measured then, switched on (`AIPlayer.guard = "guard"`), for every computer seat in
every game, games of two included. One addition: it doesn't call back an army that is breaking a rival's last-turn hold or standing on
land a win needs.

## The four cells

Computer against computer, Normal in every seat, every system on. The same seeds in every cell. "Neither" is c5422b6. Bold is out of band.
Raw rows: `docs/bench-1222/`. One faction's share moves about 6 points by chance on 60 games, 4 on 120.

| games of three, all 120 seeds | neither | guard only | land win only | **both** |
|---|---|---|---|---|
| wins Crown / Clans / CW (25-42%) | 39.2 / **23.3** / 35.0 | 39.2 / **22.5** / 29.2 | 36.7 / 25.0 / 38.3 | 35.8 / 25.8 / 37.5 |
| wins by seat 1 / 2 / 3 (25-42%) | 33.3 / 30.8 / 33.3 | 28.3 / 35.8 / 26.7 | 29.2 / 39.2 / 31.7 | 30.8 / 38.3 / 30.0 |
| draws / stalls at the turn cap | 3 / 0 | 0 / 11 | 0 / 0 | 0 / 1 |
| median length; games over 40 turns | 28; 18 | 36; 53 | 21; 3 | 25; 18 |
| games with a cheap capital fall | 74 | 43 | 53 | 27 |
| won by land | - | - | 109 | 110 |

| each seed set on its own | neither | guard only | land win only | **both** |
|---|---|---|---|---|
| 1-60: wins Crown / Clans / CW | 41.7 / **23.3** / 33.3 | 41.7 / **20.0** / 33.3 | 40.0 / **23.3** / 36.7 | 35.0 / 28.3 / 36.7 |
| 1-60: seats | 36.7 / 30.0 / 31.7 | 40.0 / 36.7 / **18.3** | 31.7 / 38.3 / 30.0 | 30.0 / 38.3 / 31.7 |
| 1-60: stalls; median; cheap falls | 0; 31; 36 | 3; 38; 18 | 0; 21; 25 | 0; 25.5; 14 |
| 61-120: wins Crown / Clans / CW | 36.7 / **23.3** / 36.7 | 36.7 / 25.0 / 25.0 | 33.3 / 26.7 / 40.0 | 36.7 / **23.3** / 38.3 |
| 61-120: seats | 30.0 / 31.7 / 35.0 | **16.7** / 35.0 / 35.0 | 26.7 / 40.0 / 33.3 | 31.7 / 38.3 / 28.3 |
| 61-120: stalls; median; cheap falls | 0; 27; 38 | 8; 36; 25 | 0; 21; 28 | 1; 25; 13 |

![the four cells](cloud-run-1222-shots/four-cells.png)

| two seats, seeds 1-30, both orders | guard off | guard on |
|---|---|---|
| Crown - Clans (40-60%) | Crown 53%; median 20; 1 stall | Crown 49%; 23; 1 |
| Crown - CW | Crown 42%; 22; 0 | Crown **33%**; 24; 5 |
| Clans - CW | Clans **37%**; 20; 3 | Clans 41%; 23; 2 |

The land win isn't in games of two at all, so these two columns cover all four cells.

**Read.**

- **Both together beat either alone, and beat what the log predicted.** It predicted a median of 23, no stalls, the Clans at 22% and
  seat 3 at 20%. Played, it is a median of 25, one stall in 120, the Clans at 25.8% and every seat between 30 and 38%. The guard's lost
  seat is gone on both seed sets, and cheap capital falls drop from 74 games to 27.
- **The Clans are not fixed.** 28.3% on the first seeds and 23.3% on the fresh ones: 25.8% pooled is one win over the floor, and the 2.5
  points above "neither" are well inside chance. What did change is that they are the first out in 19 games instead of 45.
- **Land is now how games of three end:** 110 of 120. In 61 of those nobody had been put out yet. "Last faction standing" has become
  the rare ending. That is a change to what the game is about, not only to its length.
- **It can be stopped.** The share was held 180 times and broken 68 times (38%).
- **Nothing was tuned.** The numbers and the computer's play are the first version benched, on both seed sets.
- **The guard's price in games of two stands**, because no land win ends those: the Crown falls to 33% against the Candlewake, with 5
  stalls. It lifts the Clans-Candlewake pair to 41%, into its band.
- The guard-only cells and the two-seat cells give last week's guard numbers again to the decimal.

## The fresh-eyed player

An agent that had read no code played the Crown on Noonfork through the real window (`docs/newcomer/round16.md`) and **won by land on turn
27**. It understood why the game ended and expected it. It had learned both ways to win before turn 1, from the new game screen. It
also held 13 provinces on turn 14, lost eight in two turns, and had to start again: the hold can be broken, by computers too.

| what it found about winning by land | now |
|---|---|
| Codex "How to play" said only "You win by capturing the enemy capital" | **fixed:** it names both ways to win a game of three |
| "You can lose 1 province and still win" while three of its armies were in danger: the notice never said where | **fixed:** it names your provinces a visible rival army could march on, and whose |
| the Standings count didn't say whose land it was, and "(12 wins)" read like twelve victories | **fixed:** "Clans 7, you 5 of 12" |
| it only guessed that a rival could win by land too | **fixed:** the "close" notice says so |
| "the last one standing wins" right after a rival fell, with no word of land | **fixed** |
| the win "stops the game before the last big fight": the Candlewake still had as many fighters as it did | not changed: that is the rule. See For Alex 2 |

It never saw a rival come close, so the rival's warning was not tested by a fresh player. The fixes were not shown to a new one.

Outside this lane, not touched, for whoever has the screens: on turn 2 the Plan opened without its "Seal the orders" button (once, closing
the Chronicle got past it); a click to read a province marched the selected army there (turns 19 and 20); an army's plate floated over
the wrong province (turn 25); a stack of armies can't be marched in one go.

## Design amendments (text to paste; nothing in `design/` was edited)

**`design/GAME_BRIEF.md`, core loop step 5.** It says "You win by holding enough **ascension sites** (victory provinces) or by
eliminating rivals." Replace that sentence with:

> You win a game of two by taking the enemy capital. In a game of three you win by being the last faction standing (a faction whose
> capital falls is out), or by land: own two thirds of the map's provinces, rounded up, at the end of two turns running. Everyone is
> warned when a faction comes within two provinces of that, and again on the last turn it can be stopped. Ascension sites (named victory
> provinces) are a possible later version of the land win, not a third way to win.

**`design/MILESTONES.md`, "Win condition: capture the enemy capital."** (M1). Add under it:

> Games of three (12-22): the last faction standing, or two thirds of the land held at the end of two turns running (12 of Noonfork's
> 18). Games of two are unchanged.

**`design/M2_RULER.md` §5.3** ("Capturing the enemy capital wins, and both falling in the same turn is a draw (`VictoryCheck`,
untouched)."). Add:

> That is a game of two. In a game of three a fallen capital puts its faction out, and a faction can also win by land
> (`rules/land_win.gd`). A ruler's death never ends any game.

## Bench and box notes

- The switches: `LandWinData.ON` (data/land_win.gd) and `AIPlayer.guard` (ai/ai_player.gd). The bench plays any cell on any build:
  `ASCENDANT_LAND=on|off ASCENDANT_AI=guard|off tools/autoplay/bench.sh OUT 3w`.
- With both off, the new tree plays the same games as c5422b6: a full recorded three-way game has the same md5 of seeds, orders, states
  and dice in both trees. So "neither" was played from c5422b6 itself.
- Found on the way: `three_way_records.json`'s `beasts_first` was already stale on c5422b6 for the computer's own play (last week's
  third-faction fix moved it from turn 10). The suite only replays its orders, so nothing failed. Left as it was: it still proves the
  rules didn't move.
- `tools/shots/land_shots.gd` plays a computer game and opens it as a losing seat at each step of the race.
- Shots, the suite and a bench at once overload four cores (a 30-second test run takes minutes). One at a time.

## Not verified

- No person has played it. The computers and one agent have.
- Easy computers were tested in unit tests only, not benched.
- Hotseat with two or three people: the words are built per seat and tested, but no hotseat game was played through a land win.
- Only Noonfork seats three, so the share on other map sizes is tested as arithmetic, not played.
- One rules oddity turned up in 480 games: guard only, seed 78, turn 31, Ravenhold held only Candlewake armies but still belonged to the
  Clans. No land win in that game and no rule changed there, so it is probably older; I didn't trace it.
- The guard calls armies home from attacks they would surely win, a storm at 100% odds in one staged test. That is the guard as you
  approved it and as it was measured. Six tests of other rules now run with it off so they still measure their own rule.
- Screens were looked at in 1600x900 only. The rivals' plaque still covers the end of your ruler's name while the Chronicle is open.
- The "first warning" picture was taken before the Standings count was shortened: it says "Crown: 10 (12 wins)" where the game now says
  "Crown: 10 of 12".
