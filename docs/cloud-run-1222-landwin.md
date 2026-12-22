# Cloud run 2026-12-22: the land win and the capital guard (lane LAND-WIN)

Branch `claude/ascendant-landwin-1222`, now **`claude/ascendant-1221` (2fcadc0) plus this lane's commits**. This lane first built its own land win
from the older 12-17 branch, not knowing 1221 already had one. That version was finished and pushed (1f8a19e, suite 2,552 passed) and then
dropped in favour of 1221's. Only what 1221 lacked was carried over.

## Pictures

| file (`docs/cloud-run-1222-shots/`) | what it shows | what is still wrong |
|---|---|---|
| `newcomer-rival-close.jpg` | a fresh player's first screen on turn 17, a rival at 11 of 12; they broke it to 7 | "Game loaded" still comes first in the headline |
| `last-turn-side-by-side.jpg` | the same turn of the same game without the rule and with it: the last turn to stop a rival | "None of your armies stands next to their land" is true but leaves you nothing to do; it could name the nearest army |
| `first-warning-and-results.jpg` | the "close" notice two turns earlier, and the results screen, headline "wins by land" | the results paragraph buries why the game ended in a wall of builds and mandates |
| `your-own-hold.jpg` | your own last turn to hold on, naming which of your provinces a rival could march on | says who is near, not how likely each is to fall |
| `clans-build-proposal.jpg` | the build screen, Blood of the Fang as shipped and with the proposal | still labelled "balanced" while spending 9 of its 10 power; it would need a new label |
| `four-cells.png` | 1221's computer against this lane's, guard off and on, 120 games each | the Clans' 25.8% is one win over the floor |

## HANDOFF (kept current)

**State:** done and pushed, nothing running. **Suite: 2,621 passed, 0 failed (all 242 files);** compile check 671 scripts, 0 failed. Only this log, the
pictures and the two-seat bench rows changed after it.

| commit on top of 1221 | what | to undo |
|---|---|---|
| "The land win's notice comes when someone gets close..." | screens only: a "close" notice, where to act, How to play corrected | revert it |
| "A second way for the computer to play..." and "The computer plays the race..." | `ai/ai_land.gd`, then switched on | `AIPlayer.land_play = ""` |
| "The capital guard is on in games of three" | the guard, in games of three only | `AIPlayer.guard = ""` |
| "The rivals' plaque keeps off the toolbar...", "The rivals' tags always give the land line their row" | screens only; the results headline says "by land" | revert |
| "Losing a province no longer wipes the warning...", "A rival one province short ... is said every turn" | screens only | revert |
| "A proposal, off: ... Clan Moot" | **off**; the first Clans fix, overtaken by the next row | on: `AIPlayer.three_seat_builds = AIPlayer.CLANS_PLAY_MOOT` |
| "A proposal, off: the Clans' two weak builds also take Heavy Tithes" | **off**; the better fix, waiting for Alex | on: `RulerRules.tithed_clans = true` |

The land win itself is 1221's, switched by the "Win by land" box on the new game screen (`NewGameScreen.LAND_WIN_DEFAULT`).

**Next, if picked up:** Alex's calls below; the UI list under "The fresh players".

## For Alex

1. **The guard is on in games of three, off in games of two.** You said yes to the guard. In games of three it halves the capitals lost
   cheaply. In games of two the Crown fell to 33% against the Candlewake (42% without) and five of 60 games stalled, so I left it out
   there. **My pick: leave it so.** To have it everywhere: `AIPlayer.guard_seats = 2`.
2. **Winning by land is now the usual ending:** 110 of 120 computer games of three, and in 61 of them nobody had been put out. **My pick:
   play one before deciding whether that is too common.** The numbers are at the top of `rules/land_win.gd`.
3. **The Clans: turn on Heavy Tithes for their two weak builds?** Beast-God Unbound and Blood of the Fang would each also take that mandate,
   for people and the computer alike. It is built and off. In games of three the Clans go from 25.8 to 34.2%, and against the Candlewake
   alone from 37% (too low) to 53%. Nobody leaves their band. The cost: Beast-God Unbound keeps 6 power instead of 10, so it is no longer
   the build that spends nothing, and Blood of the Fang's ruler keeps 1 instead of 5. **My pick: yes.** To turn it on:
   `RulerRules.tithed_clans = true`. This replaces my earlier idea of swapping one build for Clan Moot, which stays off.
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

| two seats, seeds 1-30, both orders (old line; replayed on this tree, guard off: the same to the last figure) | guard off | guard on |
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

## Why the Clans fall behind

Not their capital (out in 22 of 120 games, like the others) and not their seat (9, 12 and 10 wins of 40). **They stop growing after turn 4.**

| shipped game, 120 games | Crown | Clans | Candlewake |
|---|---|---|---|
| provinces at turn 4 / 8 / 12 | 3.8 / 5.4 / 6.1 | 4.0 / **3.9** / **4.0** | 4.0 / 6.3 / 6.7 |
| income at turn 8 | 62 | **34** | 52 |
| provinces lost by turn 8 | about 0.2 | **about 1.5** | about 0.2 |
| fighters at home, turns 4-12 (21 games) | 15% | **59%** | 21% |
| median turn of their wins | 25 | **31** | 23 |

They take as much as anyone by turn 4, then lose it again: 49 of 52 provinces lost had nobody in them (24 games), mostly Bramblewood to the
Candlewake and Ravenhold to the Crown. Meanwhile the army stands at home, "Keeping the garrison" on 69% of turns.

**Tried one at a time.** Sending the garrison out was the obvious fix, and it made things worse:

| garrison rule, seeds 1-60 | Clans (28.3% without) | |
|---|---|---|
| counts only enemies two moves away, not three | 23.3% | miss |
| keeps only the armies it takes, the rest goes | 18.3% | miss |
| counts the stronger rival, not both added together | 20.0% | miss |

So staying home is a symptom: they are too weak to go out. The code is out; the patch is `docs/tickets-1222/01-garrison-three-rules-miss.patch`.

**Their builds differ more than their play.** Clan Moot wins 15 of 37 (41%), Blood of the Fang 9 of 39 (23%), Beast-God Unbound 7 of 44
(16%). Clan Moot holds 5.6 provinces at turn 4, the others 3.3. Changes to Blood of the Fang, replayed on the 39 games that dealt it:

| change | Clans wins of 39 (9 without) |
|---|---|
| Drilled Ranks to Sworn Vassals | 8 |
| Iron Discipline to Sworn Vassals | 7 |
| Drilled Ranks to Heavy Tithes | 10 |
| Iron Discipline to Blood Frenzy | 10 |
| **the whole of Clan Moot** | **13** |

No single swap does it. Swapping in the whole build does, with both rivals in band:

| 120 games of three | shipped | **with the proposal** |
|---|---|---|
| wins Crown / Clans / CW (25-42%) | 35.8 / 25.8 / 37.5 | 35.0 / **29.2** / 35.0 |
| Clans, seeds 1-60 / 61-120 | 28.3 / 23.3 | 28.3 / 30.0 |
| wins by seat (25-42%) | 30.8 / 38.3 / 30.0 | 32.5 / 39.2 / 27.5 |
| stalls; median; games over 40 turns | 1; 25; 18 | 1; 25; 14 |
| cheap capital falls; won by land | 27; 110 | 29; 110 |

That was not a clean fix: all of the gain is on the second seed set, and four wins in 39 is within chance. The next one is better.

### What works: money, not land

Clan Moot's lead is made in the first three turns: 5.7 provinces against 3.2, and 47 gold a turn against 28. After that no free land is left.
So each weak build was given one more mandate, one at a time, and the games that had dealt it were replayed:

| Clans wins | shipped | + Sworn Vassals (land) | **+ Heavy Tithes (gold)** |
|---|---|---|---|
| Blood of the Fang, 39 games | 9 (23%) | 10 | **12 (31%)** |
| Beast-God Unbound, 44 games | 7 (16%) | 6 | **14 (32%)** |

Land alone did nothing; the extra gold did. Ten of these games were replayed through the switch itself and match. No third attempt was needed.

| 120 games of three | shipped | **both builds with Heavy Tithes** |
|---|---|---|
| wins Crown / Clans / CW (25-42%) | 35.8 / 25.8 / 37.5 | 35.8 / **34.2** / 29.2 |
| seeds 1-60 | 35.0 / 28.3 / 36.7 | 36.7 / 35.0 / 28.3 |
| seeds 61-120 | 36.7 / **23.3** / 38.3 | 35.0 / 33.3 / 30.0 |
| wins by seat (25-42%) | 30.8 / 38.3 / 30.0 | 31.7 / 38.3 / 29.2 |
| stalls; median; games over 40 turns | 1; 25; 18 | 1; 25; 12 |
| cheap capital falls; won by land | 27; 110 | 25; 111 |

| duels, 60 games a pair (40-60%) | shipped | **both builds with Heavy Tithes** |
|---|---|---|
| Clans - Candlewake | Clans **37%**; median 20; 3 unfinished | Clans 53%; 24; 0 |
| Crown - Clans | Crown 53%; 20; 1 | Crown 42%; 21; 0 |
| Crown - Candlewake | Crown 42% | not touched by it |
| Blood of the Fang in both | 9 of 51 (18%) | 21 of 52 (40%) |
| Beast-God Unbound in both | 20 of 31 (65%) | 26 of 34 (76%) |

**What to watch.** Beast-God Unbound was already strong in duels and gets stronger. The Crown at 42% against the Clans is near its floor.
Changing only Blood of the Fang is the smaller step: about 39 / 28 / 32 in games of three and Clans 47% against the Candlewake, but
Beast-God Unbound then stays at 16% in games of three.

## The fresh players

Agents that had read no code, playing through the real window. Reports in `docs/newcomer/`.

| round | set up as | what happened |
|---|---|---|
| 18 (first version) | a new game as the Crown | won by land on turn 27, having lost a 13-province hold on turn 14 |
| 19 | the Crown on turn 13, close to its own win | won by land on turn 20; the notice's "You can lose 2 and still win" was "exactly right" |
| 20 | a rival at 11 of 12, turn 17 | **never saw the notice:** a "Province lost" notice replaced it. Beat the rival back anyway. Fixed, with a test |
| 21 | the same turn, fixed build | saw it on the first screen, attacked that turn, and **took the Candlewake from 11 to 7 in five turns** |

**So yes: the notice makes them act, and a rival's land win can be stopped.** One game each, so a sign, not a rate. Round 21 found one more
gap: on its second turn, with the rival still at 11, no notice repeated it. It now does every turn, which no fresh player has seen yet.

For the UI lane, from the three rounds:

- An army's name plate drifts over the wrong province.
- With an army selected, a click meant to read a province marches the army there.
- Nothing warns that an empty province of yours is about to be taken (Goldmead, turn 17).
- "Can reach your capital in N turns" comes too often and doesn't say whether the walls are counted.
- "Skip playbacks?" can head the notice that carries the war horn.
- A sally was forecast to lose about 10 fighters and lost 30.
- Ordering several armies together is slow, and there is no way to cancel them together.
- The gold in the top bar and in the Chronicle disagree.

## Design amendments (text to paste; nothing in `design/` was edited)

**`design/GAME_BRIEF.md`, core loop step 5.** Replace "You win by holding enough **ascension sites** (victory provinces) or by eliminating
rivals." with:

> You win a game of two by taking the enemy capital. In a game of three you win by being the last faction standing (a faction whose
> capital falls is out) or, where Win by land is ticked, by owning two thirds of the map's provinces, rounded up, at the end of two turns
> in a row. Everyone is told when a faction comes within two provinces of that, and again on the last turn it can be stopped.

**`design/MILESTONES.md`, under "Win condition: capture the enemy capital."**

> Games of three (12-22): the last faction standing, or two thirds of the land at the end of two turns in a row (12 of Noonfork's 18).
> Games of two are unchanged.

**`design/M2_RULER.md` §6.1, only if you turn Heavy Tithes on.** In the preset table: `beast_god_unbound` mandates "Heavy Tithes", kept 6;
`blood_of_the_fang` mandates "Iron Discipline, Drilled Ranks, Heavy Tithes", kept 1.

**`design/M2_RULER.md` §5.3**, after "both falling in the same turn is a draw":

> That is a game of two. In a game of three a fallen capital puts its faction out, and a faction can also win by land. A ruler's death
> never ends any game.

## Not verified

- No person has played this.
- The Clans proposal was measured by replaying the 39 games it touches; the other 81 are the shipped rows. Three were replayed from the
  switch itself and matched.
- Heavy Tithes for the weak builds was not benched on generated maps, with the guard on in duels, or played by a person. Its wins in
  games of three are ten more in 83, on the same seeds the weakness was found on.
- Older script errors seen in the bench logs, not from this lane and not traced: `find_faction` on Nil, `forecast.gd:961`.
- The two-seat cells with the guard ON are from the old line; with it off they were replayed on this tree and match exactly.
- This play was not benched on 1221's generated maps, nor with the computer on Easy.
- Hotseat: the notice is built per seat; no hotseat game was played through a land win.
- One rules oddity on the old line (guard only, seed 78, turn 31): Ravenhold held only Candlewake armies but belonged to the Clans. No rule
  of this lane was in play there; not traced.
- The guard calls armies home even from attacks they would surely win. That is the guard as measured.

**Box:** the setup script had worked: Godot 4.5.1 and xvfb were both there. A bench, the suite and screenshots at once overload four cores.
