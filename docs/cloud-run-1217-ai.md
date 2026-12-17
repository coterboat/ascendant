# Cloud run 2026-12-17: the computer player and the shape of a game (lane AI-and-balance)

Branch `claude/ascendant-ai-1217`, from `main` b96837c. Newest work is at the bottom of each section; "For Alex" is kept current.
Linux container, 4 cores, Godot 4.5.1. A sister lane (`claude/ascendant-tickets-1217`) has the UI tickets; nothing here touches `ui/`.

## HANDOFF (successor session, kept current)

**State (12:35Z):** the successor started from `main` at ~05:00Z when the first session's branch was not yet on GitHub, then merged
that branch (dd2e507) in when it appeared (~05:55Z); everything of both is here. **Game changes kept, each its own commit:** ticket 03
(fdfaea9: a besieged capital judged by the storm's forecast; balance-neutral), the third-faction fix (fa4b2c1: sieges in games of
three; confirmed on fresh seeds 61-120) and ticket 04 (7b4196c: the capital cover in games without sieges; `main_records` and
`m5_base_records` re-recorded with proof). Every later commit is run log, tools or analysis only. **Suite:** green on 7b4196c (2,523
passed, 0 failed) and on fdfaea9 (2,521); on the merge f6fb224 one camera-glide UI test failed in a worktree under load and passed
6 of 6 on the same commit in the main checkout (nothing this lane touches).

**Habit baseline on 0ae7ecf** (`habit_count.gd`, 60 games of three): 121 capitals taken, 39 of them in a battle outside standing walls an arriving army of the owner brought on (46 such battles, 39 lost); 109 sieges of a rival capital, 41 left by the besieger (17 at the breach); 209 of 4,126 seat-turns sitting at home with the most fighters (5.1%).

**Measured and not kept:** patches 01, 01+02, 03, 04, the ruler spare, lead steps and the leader go-around (Misses). **With Alex:** the guard and Harvest switches (both sides measured)
and ticket 11's land-share readout (For Alex).

**Next steps, ranked:** (1) Alex's three calls (For Alex) decide what is built next: if the land win is a yes, build it as a rule
in the game's state with the computer playing for it, measure it with the guard on and off (`land_trace.gd` and `land_share.py` give
the offline bound). (2) The standing miss is the Clans in games of three (23.3% on seeds 1-60 and 61-120, first out 20-26 of 60): four
levers tried tonight moved them the wrong way (garrison trim, ruler spare, lead steps, Harvest); the guard_even variant was the only
setting that put them in band (25.0%). (3) Habits not yet tried: token garrisons left in a stack's path. **Every lever tried tonight that makes the strong seats act
more takes it out of the Clans in games of three;** the Clans need a lever of their own (data or their own computer), which is a
balance call for Alex if it touches Crown-Clans games.

## For Alex

Kept in the game (computer only, each its own commit you can drop): ticket 03's besieged-capital odds, the third-faction fix for
sieges in games of three, and ticket 04 (the capital cover in games without sieges too). Everything else tonight was measured and not kept, or is behind a switch that is off. Your calls, each with
the numbers in the section named:

1. **Harvest (card ASC-HARVEST-1212).** Built behind a switch, off. On: W3 14% (in band, Harvest-ruler games), the two Candlewake pairs
   40% and 39%, but the Clans fall to 18% in games of three. **My pick: on, as a state field, only if you also accept W3 read over the
   Harvest presets** (the Vigil's ruler has no Harvest) and a Clans counterweight in games of three comes next; otherwise leave W3 at
   today's 4% and restate it. It pulls against CANDLEWAKE.md section 4.2 (Harvest 1-2 a battle), so it is a design change only you can make.
2. **A land-share win for games of three (ticket 11; its section).** Read offline against 60 games as played: holding 12 of 18
   provinces for 2 turns would end games at a median 22 instead of 31 with 51 of 60 winners unchanged; half the land for 3 turns ends
   them at 15 but changes 27 winners and gives the Candlewake 48%. **My pick: 12 of 18 for 2 turns, built as a rule with the computer
   playing for it, then measured with the guard on**, because every change that closes walk-ins tonight (the guard, the gates) traded
   them for stand-offs, and a land win is the one lever that ends stand-offs without touching two-seat games. A new way to win is a
   rule and needs your yes.
3. **The capital guard (card ASC-GUARD-1212; "The two open cards").** The most conservative reading was built: the 12-12 guard
   behind a switch, off. On: cheap capital falls 36 to 18 in 60 games of three, but seat 3 wins 18%, games of three run 7 turns longer
   (a quarter past 40), and the Crown falls to 33% against the Candlewake. On fresh seeds 61-120 the same: walk-ins 38 to 25, 8 games stall to the turn cap, median 27 to 36, one seat (seat 1 there) at 16.7%. **My pick: leave it off** until something ends stand-offs
   (the land-win call); the guard and a game-ender together are the pair worth measuring. Or: turn `guard` on and accept the seat-3 and
   Crown-vs-Candlewake misses; or `guard_even` (fewer walk-ins closed for much the same cost: not recommended).

## The harness

- **`tools/autoplay/bench.sh OUTDIR [3w] [pairs] [diag]`** (new). The fixed-seed batch every change is judged on: 60 computer
  games of three on Noonfork (seeds 1-60, `three_way.gd`) and the six two-seat cells (seeds 1-30 each, both seat orders,
  `pairs.gd`), every system on, the computer at Normal in every seat. It cuts the batch into slices, one process each, four at a
  time, and a stopped run picks up where it left off. A full bench is about 35 minutes on this box.
- **`tools/autoplay/habit_count.gd`** (new). Counts the habits named below over the bench's games of three: capitals lost in a
  battle an arriving army brought on outside standing walls, sieges of a capital left by the besieger (and left at the breach),
  seat-turns sat at home with the most fighters.
- **`tools/autoplay/bench_compare.py BASE RUN ...`** (new). Puts runs side by side on the same seeds: wins by faction and seat,
  draws, unfinished games, median length, who went out first, cheap capital falls, how many games changed winner, and the pairs
  report's bands.
- **`tools/autoplay/watch.gd`** (new). Writes one computer game down turn by turn (the board, each seat's orders and its notes,
  what the turn's report said) for reading back. The simulator gained an `on_turn` hook for it; no game code changed.
- **Each run is benched from its own frozen copy of the tree** (a git worktree per commit). The first baseline of the night was
  thrown away because it ran from the working tree while I edited `ai/`: a slice started after an edit plays the edited game.
- The last run's tools are used as they were: `three_way.gd`, `pairs.gd` (the cwbal study's pair matrix), `length_diag.gd`,
  `fall_diag.gd`.

**How a change is judged** (the last run's keep rule, unchanged): games of three, each faction and each seat 25-42% and draws
under 10%; each pair 40-60% pooled over seat orders (C3); a stand-off where nothing happens is a miss, a longer game is not (the
owner, ASC-LENGTH-1211). Sixty games move about 6 points by chance at these rates (one standard error), so a shift of a few
points is called noise here, and "kept" means it cleared its own bar (the habit it was aimed at went down) without taking a band
that held before out of its range.

**How rules are versioned here** (asked for in the brief): a saved game is its record (seed and orders) replayed through the
rules, plus the computer's dice (`rules/save_game.gd`). A change to the computer (`ai/`) cannot break a save or a replay: the
loaded game replays the same orders and the computer simply plays on from there. What an `ai/` change does move is the recorded
computer games in `tests/fixtures/` (`cw0_legacy_digests`, `main_records`, `m5_base_records`, `three_way_records`); they are
re-recorded in the same commit by their own tools, and the proof that the rules did not move is that the commit touches no file
under `rules/` or `data/` (and `tools/replay_fixture.gd` replays the old records' stored orders before it writes). A change to a
rule or to data would need a switch carried in the game's state; none was made tonight unless a section below says so.

## Baseline

In the handoff section above and in `docs/bench-1217/base/`.

## The habit hunt: twenty computer games read back

Twenty games (ten of three on Noonfork, ten of two, seeds listed in `docs/habits-1217/`) were written out with `watch.gd` and read
by five readers, four games each, told to list the decisions a person would never make and to leave out anything the transcript
explained (fog, fair odds). Their reports are in `docs/habits-1217/A.md` to `E.md` as written. What they agree on, worst first:

| # | habit | seen | what it cost |
|---|---|---|---|
| 1 | **Opening its own gates.** A small army (1 to 8 fighters, or the ruler alone) is recalled into the walled capital on the turn the enemy arrives. By ticket 15's rule it fights outside and the whole garrison comes out beside it, so the walls (9 in every case) are thrown away. The note says "with the garrison inside behind them". | 10 battles (A: 6, B: 4), 9 capitals lost in them | the last blow of 9 of the 12 capital falls two readers traced; a draw instead of a win (3w 27); a 130-strong garrison pulled out by 2 fighters (3w 13) |
| 2 | **The host marches away from its own threatened capital**, or the capital is left with 0 to 5 fighters, while the seat's own note says "no army of ours is near enough to come back" or "likely loss, 5%". | 17 instances, all five readers | at least 9 eliminations, one to a single fighter with 52 of the loser's alive (3w 21) |
| 3 | **Sitting in the capital with the bigger army.** "Keeping the garrison in X: an enemy army at Y is three moves away", every turn, whatever that army's size; every home army stays. | 26 stretches of 3 to 50 turns, in 13 of 20 games | most of the sitters lost; it is the whole of one unfinished 60-turn game (pair Clans-Candlewake 28) |
| 4 | **Sieges begun and left.** A siege starts at "close (41-57%)", the walls come down, and it is left the turn they fall at "likely lose (17-39%)"; the walls repair and the same army comes back. | 25 walk-aways (A 10, B 6, C 6, D 4, E 1) | 13 turns and 160 fighters in one game, 34 turns between first siege and win in another; the other unfinished 60-turn game |
| 5 | **The whole field army staked on a coin flip "by a rough guess"** with reinforcements one or two moves behind ("Massing at ...: the road ahead is guarded by stronger armies"). | 12 battles, 9 of them total losses | 312 fighters in four battles (D), 149 in three (E) |
| 6 | **Odds that ignore the stack next door**, or two different odds for one battle in one turn's notes; "(5% by a rough guess)" as the answer to nearly every "Not besieging X yet". | about 20 | a capital on a "100%" defence; a ruler and garrison on a "24 of 24" sally |
| 7 | Hosts stepping out and back ("Pressing the win" one turn, "Pulling back: a stronger enemy army is next to it" the next); big stacks circling without meeting. | about 40 stretches | about 200 army-turns |
| 8 | Token garrisons of 1 to 4 left in front of a stack; recruits ordered into a fort that falls that turn; notes that announce a move the orders do not hold; a ruler with no kept power fighting Free Holds on turns 1 to 3. | many, small | fighters and gold, no game by itself |

Not found by any reader: a bad move explained by fog; a seat ignoring an empty rival capital it could see.

**The three taken on tonight** are 1 (the gates), 4 (the siege left at the breach) and 3 (the garrison), with ticket 03's rough
odds (the cause under 5 and part of 6) as a fourth. Habit 2 is tickets 13, 14 and 18, taken up after them.

## A second habit hunt (the successor session, 20 more games)

A subagent read 20 stories (12 games of three, seeds 1-12; 8 two-seat games, both seat orders of each pair) and listed what a person
would never do. Ranked by cost and frequency (its counts, spot-checked where noted):

1. **The capital turtle.** `_size_garrison` holds every army at home while a rival army stands 2-3 moves off and this turn's recruits
   alone wouldn't hold; the losing seat of every two-seat game sits on 1-4 provinces for 6-18 turns ("Keeping the garrison in ...").
2. **Sieges left on the breach turn.** A siege starts at 45% open odds; on the turn the walls fall the stay check asks again and the
   army leaves ("Leaving the siege of Fangridge ... (the walls fall this turn)"): 16 sieges lifted by the besieger in 12 of 20 games,
   11 of 22 such notes on the breach turn.
3. **A third faction counted as the defender's ally.** `AISieges._open_odds` adds every enemy army within REACH of the fort, of any
   faction, to the garrison's side; in games of three a rival's host next door makes a siege look hopeless ("Not besieging Fangridge
   yet: in the open we likely lose (5%)" with ~60 against 31 and the Candlewake's ~100 nearby). ~420 such notes, 90% in games of three.
4. Storms forecast at 75-100% that failed (5 of 171). **Not acted on:** recruits are placed after the battles phase
   (TurnResolver.resolve), so the subagent's "same-turn recruits" cause is wrong; the cause was not found.
5. The leader "Massing ... the road ahead is guarded by stronger armies" for 6-10 turns while far ahead (7 games).
6. 1-3-unit garrisons left in forts in the path of huge armies (~53 wipe-outs in 8 of 12 games of three).
7. The stand-off rule marching the capital garrison out before a walk-in (7 of 24 falls in games of three).
8. Rulers dying in turn 1-4 fights against Free Holds at 95-100% odds (7 deaths in 5 games).

It agrees with the first hunt on habits 3 (its 1), 4 (its 2) and 6 (its 3, the third faction counted as the garrison's ally, which
the first hunt saw as "odds that ignore the stack next door" from the other side). Its stories were written by
`tools/autoplay/game_story.gd` (the successor's twin of `watch.gd`, kept because the review was read from it).

## Ticket 11: a land-share win for games of three, read against the games as played (analysis for Alex; no game change)

`tools/autoplay/land_trace.gd` plays three_way.gd's 60 games (on 0ae7ecf; its seed-1 game matched, Crown on turn 24) and writes each
faction's province count at every turn end (`docs/bench-1217/land/`); `tools/autoplay/land_share.py` reads where each "hold SHARE of
Noonfork's 18 provinces at T turn ends running" win would have ended them. The computer does not play for such a win, so this is the
upper bound of what the rule would do to games as they are today, not a measurement of the rule.

| share, turns held | games it ends | median length | q75 | at 16 or fewer | same winner as played | wins Crown / Clans / CW % | seats 1/2/3 % |
|---|---|---|---|---|---|---|---|
| as played (no land win) | - | 31 | - | 2 | 60 | 42 / 23 / 33 | 37 / 30 / 32 |
| 9/18, 3 | 58 | 15 | 20 | 35 | 33 | 38 / 13 / 48 | 32 / 37 / 32 |
| 10/18, 3 | 53 | 20 | 22 | 18 | 40 | 32 / 15 / 52 | 30 / 33 / 35 |
| 11/18, 3 | 49 | 21 | 25 | 12 | 46 | 35 / 18 / 45 | 30 / 30 / 38 |
| 12/18, 2 | 46 | 22 | 26 | 8 | 51 | 40 / 20 / 38 | 32 / 28 / 38 |
| 12/18, 3 | 42 | 23 | 27 | 6 | 52 | 38 / 20 / 40 | 30 / 30 / 38 |

(the full grid, shares 9-12 and holds 2-5, is the script's output.)

**With the guard on** (the same 60 seeds, `ASCENDANT_AI=guard`; its rows matched the guard bench's 60 of 60;
`docs/bench-1217/land/land_guard_seeds_1-60.jsonl`): the guard's games run a median 38, and a land win would end nearly all of them,
the three turn-cap stalls included:

| guard on; share, turns held | games it ends | median | q75 | same winner as played | wins Crown / Clans / CW % | seats 1/2/3 % |
|---|---|---|---|---|---|---|
| as played (guard, no land win) | - | 38 | - | 60 | 42 / 20 / 33 (3 unfinished) | 40 / 37 / 18 |
| 11/18, 3 | 60 | 21.5 | 28 | 42 | 38 / 15 / 47 | 27 / 42 / 32 |
| 12/18, 2 | 57 | 23 | 31 | 47 | 38 / 22 / 40 | 35 / 45 / 20 |
| 12/18, 3 | 54 | 24 | 34 | 50 | 38 / 23 / 38 | 37 / 43 / 20 |

So the pair (guard + 12 of 18 for 2 turns) would end games of three at a median 23 with no stalls left, but it does not fix the seat
that the guard pushes out (seat 3 here at 20%), and the Clans stay at 22%.

 **Read:** a land win shortens games of three a lot (median 31 to
15-23) but every threshold favours the Candlewake, who spread wide, and none lifts the Clans into the band. Half the land for 3 turns
(the 12-11 suggestion) hands 27 of 60 games to someone other than the eventual winner and the Candlewake 48%. Two thirds for 2 turns
(12/18, 2) is the gentlest that still cuts the median by 9 turns: 51 of 60 winners unchanged, Crown 40 / Clans 20 / CW 38. It is a new
rule (a new way to win, shown in the Standings and the codex), so it is Alex's call; not built.

## The two open cards, both sides measured (patches 05+06 and 07, switches off; nothing in the game changed)

Each from a frozen tree of 0ae7ecf with the patches applied (05 is inert in these games: every bench game has sieges), the switch set
through `ASCENDANT_AI`; "off" is 0ae7ecf itself (with the switches applied and unset, seeds 1-3 replayed it exactly). Same seeds:
60 games of three, seeds 1-60; pairs seeds 1-30, both seat orders.

### The capital guard (tickets 13, 14, 18; card ASC-GUARD-1212)

`guard`: `_cover_capital` also looks three moves out, for every computer seat in every game (two-seat games too, ticket 13), asking
the far ring for HOLD_TARGET (65%). `guard_even`: the same, the far ring asking only for an even chance (ticket 14's try 2).

| | off (today) | guard | guard_even |
|---|---|---|---|
| three-way wins Crown / Clans / CW (25-42%) | 41.7 / **23.3** / 33.3 | 41.7 / **20.0** / 33.3 | 40.0 / 25.0 / 30.0 |
| three-way seats 1 / 2 / 3 (25-42%) | 36.7 / 30.0 / 31.7 | 40.0 / 36.7 / **18.3** | **43.3** / 31.7 / **20.0** |
| draws / unfinished (of 60) | 1 / 0 | 0 / 3 | 0 / 3 |
| median length; mean; games over 40 turns | 31; 31.8; 11 | 38; 39.0; 25 | 36; 37.1; 25 |
| games with a cheap capital fall (loser Crown / Clans / CW) | 36 (13 / 8 / 22) | **18** (7 / 4 / 10) | 26 (6 / 12 / 14) |
| first out by seat 1 / 2 / 3 | 19 / 23 / 18 | 15 / 19 / 24 | 18 / 19 / 23 |
| pairs Crown-Clans (pooled; median) | Crown 53%; 20 | Crown 49%; 23 | Crown 52%; 21 |
| pairs Crown-CW (C3 40-60%) | Crown 42%; 22 | Crown **33%**; 24 (5 unfinished) | Crown **36%**; 24 |
| pairs Clans-CW | Clans **37%**; 20 | Clans 41%; 23 | Clans **31%**; 21.5 (6 unfinished) |

**Fresh seeds (61-120), guard off and on**, to test whether seat 3's drop is the guard or these seeds:

| 60 games of three, seeds 61-120 | off | guard |
|---|---|---|
| wins Crown / Clans / CW | 36.7 / 23.3 / 36.7 | 36.7 / 25.0 / **25.0** |
| seats 1 / 2 / 3 | 30.0 / 31.7 / 35.0 | **16.7** / 35.0 / 35.0 |
| draws / **unfinished** / median; mean; over 40 turns | 2 / 0 / 27; 27.6; 7 | 0 / **8** / 36; 40.6; 28 |
| games with a cheap capital fall (loser Crown / Clans / CW) | 38 (11 / 11 / 24) | 25 (11 / 6 / 13) |
| games changed (winner) | | 58 (33) |

On new seeds it is seat 1, not seat 3, that falls out of the band: **which seat suffers is seed noise; that one seat does is not**
(each time one seat loses about half its wins). What holds on both seed sets: walk-ins down by a third to a half, games 7-9 turns
longer at the median, and stalls to the turn cap (3 and 8 of 60). On these seeds the Candlewake fall to 25.0%.

**Read:** the guard does what it is for (cheap falls halve with `guard`), and it costs what the 12-11/12-12 runs found: seat 3 out
first more often (18 to 24 of 60, so it wins 18-20%), games of three 5-7 turns longer with a quarter of them past 40 turns, and the
Crown under the floor against the Candlewake. `guard_even` is the weaker guard and closes fewer walk-ins (26) for most of the same cost.
Why seat 3 suffers was not found (rules resolve simultaneously; seat order reaches the computer only through its dice and tie-breaks).

### Harvest at W3 (ticket 12; card ASC-HARVEST-1212)

`harvest`: Harvest 8,8,9,9 and 3 from a Free Hold, the Candlewake computer's recruiting capped at 45% of income when its ruler has
Harvest (the 12-11 try 3 without its dearer Tallow Levy). It is a rule and data change behind a static switch (`RulerData.harvest_trial`);
if taken up it must become a field of the game's state so saves replay through the numbers they were played with.

| | off (today) | harvest |
|---|---|---|
| W3: Harvest's share of the force, Harvest-ruler games (10-20%) | 4% | **14%** (all games, the Vigil's included: 8%) |
| pairs Crown-CW (C3 40-60%) | Crown 42%; median 22 | Crown 40%; 25 (3 unfinished) |
| pairs Clans-CW | Clans **37%**; 20 | Clans **39%**; 20 (3 unfinished) |
| three-way wins Crown / Clans / CW | 41.7 / **23.3** / 33.3 | 40.0 / **18.3** / 38.3 |
| three-way seats; unfinished; median | 36.7 / 30.0 / 31.7; 0; 31 | 30.0 / 31.7 / 35.0; 1; 29 |
| cheap capital falls (loser Crown / Clans / CW) | 36 (13 / 8 / 22) | 35 (13 / 11 / 18) |

**Read:** W3 lands in band on the Harvest-ruler reading with both two-seat pairs at or near the floor (Crown 40%, Clans 39%: one
game short), but in games of three the stronger Candlewake take five points from the Clans, already the weakest.

## Changes, one at a time

The first session's seven patches are in `docs/tickets-1217/`; the successor's kept changes follow, newest first.

## Ticket 04: the capital cover in games without sieges (patch 05; kept)

`_cover_capital` (an enemy army two moves from the capital calls armies home when what can hold it next turn falls short) now runs in
every game, not only in games with forts and sieges; the siege-only branches are guarded. No game the screens make is affected (all
have sieges); tests and custom setups without sieges are. Test: `test_ai_capital_cover.gd` (the first session's, from patch 05).
`main_records` and `m5_base_records` are re-recorded in this commit by `tools/replay_fixture.gd`, which first replayed every stored
record from its orders turn for turn ("the rules are unchanged": 5 records, 104 turns; 8 records, 145 turns); the commit touches no
file under `rules/` or `data/`. `cw0_legacy_digests` and `three_way_records` did not move.

| computer against computer, sieges off, seeds 1-100 | before | after |
|---|---|---|
| M1 (no rulers): Crown / Clans wins; median; mean | 23 / 77; 19; 19.9 | 23 / 77; 19; 20.4 (3 games longer, 0 winners changed) |
| rulers, paths, Free Holds: Crown / Clans; unfinished; median; mean | 43 / 52 (1 draw); 4; 17; 19.5 | 42 / 53 (1 draw); 4; 17.5; 19.8 |

Neutral, as expected: it closes a hole the games people play never had. Kept because the ticket asks for it and the behaviour is the
same in every game now.

## Finding 3: a third faction's host is no ally of a rival's garrison (kept)

**Change:** `AISieges._open_odds` (the open-field battle a siege's start and stay rules judge: the garrison plus every enemy army within
REACH of the fort) counts, in a game of three, only the fort owner's armies as coming to its help. Two-seat games keep the old count
(byte gates untouched). Test: `test_ai_three_way_target.gd::test_a_third_faction_s_host_is_no_ally_of_the_garrison_in_the_open`
(Crown 26 at Grimtor against the Clans' garrison of Fangridge: 95% alone, 40% before the fix once a Candlewake host of 61 stands at
Redfallow; 95% with it after).

| 60 games of three, seeds 1-60 | before (ticket 03 commit) | after |
|---|---|---|
| wins Crown / Clans / CW (25-42%) | 40.0 / **23.3** / 35.0 | 41.7 / **23.3** / 33.3 |
| wins by seat 1 / 2 / 3 | 30.0 / 35.0 / 33.3 | 36.7 / 30.0 / 31.7 |
| draws / unfinished / median length | 1 / 0 / 31 | 1 / 0 / 31 |
| mean length; q75; games over 40 turns | 32.2; 42; 15 | 31.8; 37; 11 |
| cheap capital falls (by loser Crown / Clans / CW) | 34 (14 / 7 / 20) | 36 (13 / 8 / 22) |
| games changed | | 18 of 60 (winner in 6) |

**Checked again on fresh seeds 61-120** (fdfaea9 against the guard tree with its switch off, which replays 0ae7ecf):

| 60 games of three, seeds 61-120 | before (fdfaea9) | after |
|---|---|---|
| wins Crown / Clans / CW | 41.7 / **18.3** / 33.3 | 36.7 / 23.3 / 36.7 |
| seats 1 / 2 / 3 | 28.3 / 30.0 / 35.0 | 30.0 / 31.7 / 35.0 |
| draws / unfinished / median; mean; over 40 | 2 / 2 / 26.5; 29.1; 8 | 2 / 0 / 27; 27.6; 7 |
| cheap capital falls | 36 | 38 |
| games changed (winner) | | 14 (7) |

On new seeds it helps the Clans (5 points, still under the band's floor by 1.7) and ends the two stalled games: the keep stands.

Faction and seat shares move by one or two games: noise at 60 games. The long tail is what it was meant to touch and it shortens
(over 40 turns 15 -> 11; q75 42 -> 37); the median does not move. Cheap falls +2 is noise. Kept as a bug fix that clears its bar (no
faction or seat further out of band than before; the Clans' 23.3% is the standing miss). Gates (`test_cw0_byte_gate`,
`test_three_way_records`) pass.

## Ticket 03: the computer overrates walls with a small garrison (kept)

**Read first.** Most of the ticket was already fixed by newcomer round 4's work (12-09): at Normal the defence of the capital against
an army next door is the storm's own forecast (`AISieges.defense_rate`), and a recall is judged as the relief battle outside the walls
it is. A probe today: 6 Spearmen in Crownkeep against 40 Clans next door is "likely loss, 5%" at Normal and at Easy. **What was left:**
once the capital is besieged, `_under_siege` still set the capital's defence (`_home_rate`, which decides whether recruits stay home and
the magic computer defends) from the walls-only rough guess: 20 Crown against 30 Clans inside full citadel walls read 47% where the
storm's forecast says 4%; 27 against 35 read 50% against 17%.

**Change:** `AISieges._besieged_rate`: at Normal a besieged capital is judged by `Forecast.storm_odds` at the walls as they stand (the
battles phase comes before the sieges phase, so a storm this turn meets today's walls), worst over the besieging factions; Easy and
other forts keep the rough guess. The note says it: "Holding Crownkeep against the siege: its walls (9) drop to 0 in 3 turns. If they
storm it now, our odds as defender: likely loss, 4%." Test: `test_ai_sieges.gd::test_a_besieged_capital_is_judged_by_the_storm_s_forecast_not_the_walls_alone`
(the ticket's 6 against 40 below 50%; fails on main, passes here).

| 60 games of three, seeds 1-60 | before | after |
|---|---|---|
| wins Crown / Clans / CW | 40.0 / 23.3 / 35.0 | 40.0 / 23.3 / 35.0 |
| seats / draws / median | 30.0 / 35.0 / 33.3; 1; 31 | same |
| cheap capital falls | 34 (14 / 7 / 20) | 34 (14 / 7 / 20) |
| games changed | | 1 of 60 (length only; no winner changed) |

Balance-neutral, as a fix to an estimate should be; kept as a correctness fix with its note. The byte gates (`test_cw0_byte_gate`,
`test_three_way_records`, the systems-off tests) pass unchanged.


## Misses

### Story finding 5, a land leader goes around a guarded road (`10-leader-go-around-miss.patch`): not kept

When the main army would mass before a road guarded by stronger armies and we hold LEAD_MARGIN (2) more provinces than every rival
still in the game, it takes land around the road (`_go_around`, the aggressive temperament's move) instead of waiting.

| 60 games of three | before (0ae7ecf) | go around |
|---|---|---|
| wins Crown / Clans / CW | 41.7 / **23.3** / 33.3 | 43.3 / **15.0** / 36.7 |
| seats 1 / 2 / 3 | 36.7 / 30.0 / 31.7 | 36.7 / 31.7 / 26.7 |
| draws / unfinished / median; mean; over 40 | 1 / 0 / 31; 31.8; 11 | 1 / 2 / 30; 31.8; 11 |
| cheap capital falls (loser Crown / Clans / CW) | 36 (13 / 8 / 22) | 34 (10 / 11 / 18) |
| games changed (winner) | | 37 (14) |

It does not shorten games (mean and long tail unchanged) and the leader's land grab comes out of the weakest seat: the Clans lose a
third of their wins. Pair cells stopped once the three-way result decided it.


### A Clans counterweight: both rivals turn harder on a runaway leader (`09-lead-steps-miss.patch`): not kept

Games of three only (`_objective_for`): a rival LEAD_MARGIN (2) provinces past the other counted one step nearer; now one step more
for every further 2 provinces, so the leader, not the weakest seat (the Clans, first out 26 of 60), draws both rivals.

| 60 games of three | before (0ae7ecf) | lead steps |
|---|---|---|
| wins Crown / Clans / CW | 41.7 / **23.3** / 33.3 | 40.0 / **20.0** / 36.7 |
| seats 1 / 2 / 3 | 36.7 / 30.0 / 31.7 | 33.3 / 30.0 / 33.3 |
| first out Crown / Clans / CW | 14 / 26 / 20 | 16 / 20 / 23 |
| draws / unfinished / median; games over 40 | 1 / 0 / 31; 11 | 1 / 1 / 29; 14 |
| cheap capital falls (loser Crown / Clans / CW) | 36 (13 / 8 / 22) | 41 (17 / 10 / 22) |

The Clans survive the opening more often (first out 26 to 20) but do not convert it: they win two fewer games. Within noise on the
win shares, the wrong way on the one that matters. Not kept.


### Story finding 8, the ruler sits out a fight its army wins without it (`08-ruler-spare-miss.patch`): not kept

`AIPlayer._spare_ruler`: when the main army attacks (an enemy army or a Free Holds garrison) and wins by the forecast at 90% or more
without the ruler, a ruler with no Harvest stays where it is safe (the note: "out of the fight at Grimtor: the main army wins it
without the Ninth Fang (likely win, 95%), and a ruler can fall even in a battle its side wins"). Aimed at rulers lost in won battles
(7 deaths in 20 games, the Clans losing Warband Muster while leaderless).

| 60 games of three | before (0ae7ecf) | ruler spare |
|---|---|---|
| wins Crown / Clans / CW | 41.7 / **23.3** / 33.3 | 36.7 / **20.0** / 40.0 |
| seats 1 / 2 / 3 | 36.7 / 30.0 / 31.7 | 35.0 / 36.7 / 25.0 |
| draws / unfinished / median | 1 / 0 / 31 | 1 / 1 / 31 |
| cheap capital falls (loser Crown / Clans / CW) | 36 (13 / 8 / 22) | **44** (15 / **17** / 18) |
| games changed (winner) | | 51 (26) |

The Clans' capital falls cheaply twice as often: their ruler holding back at home or behind the host does not stop the walk-ins it
was apparently deterring by marching with (and fighting beside) the main army, and the Candlewake gain. The pair cells were stopped
once the three-way result decided it.


### Patch 03, the rough odds recalibrated (ratio to the 6th power, WALLS_ROUGH 0.15): not kept

From a frozen tree of dc958a6 + patch 03; before is 0ae7ecf (identical in these games). Same seeds.

| | before | patch 03 |
|---|---|---|
| three-way wins Crown / Clans / CW | 41.7 / **23.3** / 33.3 | 38.3 / **20.0** / 33.3 |
| three-way seats 1 / 2 / 3 | 36.7 / 30.0 / 31.7 | 38.3 / 30.0 / **23.3** |
| draws / unfinished / median | 1 / 0 / 31 | 3 / 2 / 29 |
| cheap capital falls | 36 | 36 |
| pairs Crown-Clans | Crown 53%; 20; 1 unf | Crown 60%; 20; 3 unf |
| pairs Crown-CW | Crown 42%; 22; 0 unf | Crown 55%; 25.5; 4 unf |
| pairs Clans-CW | Clans **37%**; 20; 3 unf | Clans **36%**; 23; 5 unf |

A truer rough guess changes who wins (24 of 60 three-way games) mostly toward the Crown, whose army composition the calibration was
fitted on; seat 3 leaves the band and unfinished games rise in every cell. The calibration itself (fitted on Crown and Clans units
only, no rulers or magic) is the likely reason; ticket 03's own case is already fixed by the forecast (kept commit). Not kept.


### Patches 01 (the breach turn's slack) and 01+02 (keep the gates shut): measured, not kept

Each from a frozen tree of 0ae7ecf with the patch(es) applied, same seeds; "before" is 0ae7ecf (the third-faction fix).

| 60 games of three, seeds 1-60 | before | 01 alone | 01 + 02 |
|---|---|---|---|
| wins Crown / Clans / CW (25-42%) | 41.7 / 23.3 / 33.3 | 41.7 / 21.7 / 35.0 | 38.3 / 23.3 / 31.7 |
| seats 1 / 2 / 3 | 36.7 / 30.0 / 31.7 | 35.0 / 28.3 / 35.0 | 33.3 / 26.7 / 33.3 |
| draws / **unfinished** / median length | 1 / 0 / 31 | 1 / 0 / 31 | 0 / **4** / 33 |
| mean length; q75; games over 40 turns | 31.8; 37; 11 | 31.4; 36; 10 | 35.4; 41; 15 |
| cheap capital falls (loser Crown / Clans / CW) | 36 (13 / 8 / 22) | 34 (12 / 8 / 21) | 32 (13 / 7 / 17) |
| games changed (winner) | | 4 (2) | 54 (20) |
| pairs Crown-Clans | Crown 53%, median 20, 1 unf | Crown 53%, 20, 1 unf (same games but one length) | not run |

- **01 alone barely fires** (4 games of 60 change at all); nothing moves beyond a game or two. With no measurable effect on its habit
  or on any band it is not kept: a change that does nothing measurable is not worth a moved fixture. (Its Candlewake pair cells were
  stopped part-way once 01+02 had decided the pair.)
- **01 + 02 trades walk-ins for stand-offs.** Shutting the gates cuts cheap capital falls by four (the Candlewake's 22 to 17: the
  habit it aims at), but four games now run to the turn cap with nobody able to finish, and the long tail grows (over 40 turns 11 to
  15, median 31 to 33). By the keep rule (a stand-off where nothing happens is a miss) it is not kept. It is the ticket 14/18 pattern
  again: every rule that makes a capital harder to take in a game of three turns some games into stand-offs, and the counterweight
  has to be something that ends games (ticket 11), not another AI distance or threshold.

### Habit 3, the garrison sized to the threat (patch 04; the successor's twin `04b-garrison-trim-miss.patch`): not kept

`_size_garrison` keeps the strongest home armies only until they and this turn's recruits reach the ratio the recruits alone were
asked for, and frees the rest (the note says so). Measured on top of the third-faction fix (fa4b2c1), same seeds, from a frozen tree.

| | before (fa4b2c1) | garrison trim |
|---|---|---|
| three-way wins Crown / Clans / CW (25-42%) | 41.7 / **23.3** / 33.3 | 43.3 / **15.0** / 40.0 |
| three-way seats 1 / 2 / 3 | 36.7 / 30.0 / 31.7 | 33.3 / 31.7 / 33.3 |
| draws / unfinished / median | 1 / 0 / 31 | 0 / 1 / 30 |
| cheap capital falls (loser Crown / Clans / CW) | 36 (13 / 8 / 22) | 34 (12 / **12** / 16) |
| three-way games changed (winner) | | 48 (15) |
| pairs Crown-Clans (pooled, median) | Crown 53%, 20, 1 unfinished | Crown 53%, 19, 2 unfinished |
| pairs Clans-CW (pooled, median) | Clans 37%, 20, 3 unfinished | Clans 37%, **25**, 0 unfinished, 1 draw |

**What it showed:** the "turtle" is what keeps the Clans' capital: freed, their home armies leave and the capital falls cheaply
half again as often (8 to 12), the Clans drop 8 points to 15.0%, and the Candlewake gain. In two-seat games it changes nothing for
the loser (same shares) and makes Clans-Candlewake games longer. The habit the readers saw is real, but it is a symptom of being the
weaker seat, not a cause of losing; it is the same lesson as ticket 14 (more garrison, fewer walk-ins) from the other side.
(Crown-CW pair cells for this change were still running when it was judged; the three-way miss decides it.)


None measured.

## The first session's handoff (05:10Z, kept as written)

**State of the branch at this handoff:** the game is `main` b96837c, unchanged. The commits here add tools and docs only:
the bench, the habit counter, the game watcher, the baseline, the habit hunt's five reports and seven untested-in-bulk patches.
Checks on the pushed head: `tools/compile_check.gd` 638 scripts, 0 failed. The full suite was green on the tree before the
tools were added (2,520 passed, 0 failed, on b96837c); it was **not** re-run on the pushed head (tools and docs only).

**Do not re-measure the baseline.** It is in `docs/bench-1217/base/` (`three_way.md`, `pairs.md`, and the 60 rows of
`three_way_seeds_1-60.jsonl`), played from a frozen worktree of 01d7264 (game files = main b96837c), seeds 1-60 (three seats) and
1-30 (each of the six two-seat cells). It reproduces the last run's baseline to the decimal:

| games of three, seeds 1-60 | baseline |
|---|---|
| wins Crown / Clans / CW (25-42%) | 40.0 / 23.3 / 35.0 |
| wins by seat 1 / 2 / 3 (25-42%) | 30.0 / 35.0 / 33.3 |
| draws / unfinished | 1 / 0 |
| median length (finished) | 31 |
| first out Crown / Clans / CW | 14 / 26 / 20 |
| games with a cheap capital fall (loser Crown / Clans / CW) | 34 (14 / 7 / 20) |
| violations and errors | 0 |

| two seats, seeds 1-30, both orders | baseline |
|---|---|
| Crown - Clans | Crown 53% (59 decisive of 60), 1 unfinished, median 20 |
| Crown - CW | Crown 42% (60 of 60), 0 unfinished, median 22 |
| Clans - CW | Clans 37% (57 of 60), 3 unfinished, median 20: C3 miss, as before |
| W3 | Harvest 4% of the force in Harvest-ruler games (86 games): miss |
| W5 | median decisive game 21 turns: miss |

**How to run it.** `tools/autoplay/bench.sh OUTDIR [3w] [pairs] [habits] [diag]` (env `JOBS`, `CELLS`, `TREE`, `ASCENDANT_AI`), then
`tools/autoplay/bench_compare.py BASE_DIR RUN_DIR ...`. To compare against tonight's baseline, lay the saved rows out as a
run directory (`mkdir b && cp docs/bench-1217/base/three_way_seeds_1-60.jsonl b/3w_00.jsonl && cp docs/bench-1217/base/pairs.md b/`).
A full bench (3w + pairs) took about 35 minutes with three processes; `habits` is another 60 games of three.

**In flight when stopped (nothing measured, nothing kept).** Seven changes were written, each with tests that pass on their own
(`tests/runner.gd --only=`), stacked in this order, and saved as patches in `docs/tickets-1217/` (each a diff against the one
before it; 01 applies to the pushed head). Their benches were queued and killed at the stop: the first (01) had 6 of 30 slices,
so there are **no before/after numbers for any of them**. None is in the game.

| patch | what | where it comes from | known loose ends |
|---|---|---|---|
| 01-siege-breach-slack | the breach turn of a siege asks for the start odds less 8 points, not the start odds (`AISieges.BREACH_SLACK`) | habit 4: 25 sieges begun at "close" and left the turn the walls fell | moves cw0 and three-way fixtures |
| 02-keep-gates-shut | `AIPlayer._keep_gates_shut`: no army of ours marches into our own walled, garrisoned fort as an enemy arrives when the garrison alone behind the walls holds better (the storm forecast, both ways) | habit 1: the last blow of 9 of 12 capital falls; in a probe, 16 behind walls of 9 hold 62% against 22 and 0% once 2 Spearmen walk in | alone, it makes `test_a_stand_off_becomes_a_siege...` fail (the besieger then walks away at the breach); with 01 under it the test passes |
| 03-rough-odds-ticket-03 | `_rate_from_ratio` as the ratio to the 6th power, not squared; `WALLS_ROUGH` 0.25 to 0.15 | ticket 03, measured: 220 Crown-Clans battles against the forecast, fitted power 5.5-7, walls overrated by about a quarter (rmse 0.22 to 0.11) | fails `test_ai_magic::test_the_magic_plan_ignores_what_the_view_hides` (the garrison now sallies at 99% instead of holding and warding; the test's position needs a stronger enemy); moves all four fixtures |
| 04-garrison-sized-to-threat | `_size_garrison` keeps the strongest home armies until they and the recruits hold, and frees the rest | habit 3: a seat sat at home with the biggest army in 13 of 20 games | moves all four fixtures |
| 05-ticket-04-cover-without-sieges | `_cover_capital` runs in games without sieges | ticket 04 | moves `main_records`, `m5_base_records`; no bench plays such games |
| 06-guard-switch | tickets 13, 14, 18: the last run's guard (reach 3) for every seat in every game, behind `AIPlayer.guard` ("" off, "guard", "guard_even" = ticket 14's try 2), set by the bench through `ASCENDANT_AI` | the open card on the guard: built behind a switch, both sides to be measured | off by default, so no fixture moves |
| 07-harvest-trial-switch | ticket 12: Harvest 8,8,9,9 and 3 from a Free Hold with the Candlewake computer's recruiting capped at 45% of income for Harvest rulers (the last run's try 3 without its dearer Tallow Levy), behind `RulerData.harvest_trial`, set by `ASCENDANT_AI=harvest` | the open card on Harvest | pulls against design/CANDLEWAKE.md §4.2 (1-2 a battle), so off by default; if taken up it must become a field of the game's state (saves replay through these numbers) |

A local full-suite run on the whole stack was started and killed at 217 tests; expect the four byte-gate fixtures to fail until
re-recorded (`tools/cw0_gate.gd -- --record --note`, `tools/three_way_gate.gd -- --record --note`, `tools/replay_fixture.gd
[-- --m5] --note`).

**Ranked next steps.**
1. Bench 01 alone, then 01+02, against the saved baseline, with `habits` beside each (the bars: `left_at_breach` down for 01,
   `gates_fell` down for 02; on the baseline, three-way seed 52 alone shows 2 gates opened and 2 capitals lost by them).
2. Then 04 (the garrison), then 03 (rough odds: the biggest behavioural change, every threshold moves with it), one at a time.
3. Then the two switches, each side on the same seeds: `ASCENDANT_AI=guard`, `guard_even`, `harvest` (Harvest needs only the
   four Candlewake cells: `CELLS="kingdom>candlewake candlewake>kingdom beasts>candlewake candlewake>beasts"`).
4. Ticket 11: nothing built; the habit hunt says the stand-offs are habits 3 and 4 (the two unfinished 60-turn games read were
   one of each), so re-read length after 01 and 04.
5. Habits not touched: the host marching away from a threatened capital (habit 2, which the guard is for), odds that ignore the
   stack next door, reinforcements "massing" one move behind a siege, recruits ordered into a fort that falls that turn.

**Box gotchas.** Bench from a frozen worktree, never the tree you edit (a slice started after an edit plays the edited game; the
first baseline was thrown away for it). A worktree needs its own `.godot` (copy the imported one). `xargs -I{}` strips quotes:
the bench uses `xargs -d '\n' ... bash -c 'eval "$0"'` (a `>` in a cell id otherwise becomes a redirect). Scratch scripts run
with `-s /abs/path.gd` against `--path` of any tree. The suite takes about 25 minutes of one core; a full bench about 35 with
the other three.

**Not verified.** No patch has bench numbers. The habit counts in the table below are the readers' counts from transcripts, not
re-counted by `habit_count.gd` (which was run on one game only: baseline three-way seed 52). `bench.sh`'s `habits` and `diag`
targets and its `TREE` and `CELLS` options were written tonight and never run to completion. The calibration behind patch 03
used Crown and Clans units only (no Candlewake, no rulers, no magic).
