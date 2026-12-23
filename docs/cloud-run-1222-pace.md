# Cloud run 2026-12-22: the pace of play (lane PACE)

Branch `claude/ascendant-pace-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green), with the announce, province-defense
and commanders lanes merged in (see "Merged").

Alex, after a game as the Crown: "We're also going to, in general, lower the whole pace of play. I enjoy the faster premise. Like, I don't
want every game to be like 80 turns or whatever. But, granted, that was a stomp, but by turn 12, I basically had every single thing
researched minus the spells. By turn 15, everything was researched, and I was just shitting out armies."

## HANDOFF (kept current)

- **State:** built, playable, pushed. Standard is the new default; Quick is the game as it was; Long exists and is only lightly measured.
- **To see it:** New game. On the seed's row: "Pace: Standard". Hover it for one line a preset; right-click for the Codex page.
  In a game the research panel, the Magic tab, the fort panel and the Codex all quote that game's numbers.
- **The one table:** `data/pace.gd`. A row is a preset: eight research prices by kind, four recruit limits by fort level.
  `PaceData.DEFAULT` is what a new game starts at.
- **Bench it:** `ASCENDANT_PACE=standard` (or `quick`, `long`). `tools/autoplay/bench.sh` plays Standard unless told. For the pace's own
  measures: `godot --headless --path . -s tools/autoplay/pace_trace.gd -- --games 120 --pace standard --jsonl OUT.jsonl`, then
  `python3 tools/autoplay/pace_report.py LABEL OUT.jsonl`.
- **Suite:** 2,724 passed, 0 failed (all 247 files), run on 34f8305; only this log, bench rows and one tool line changed after it.
  Compile check: 696 scripts, 0 failed, after taking the province-defense lane's own later fix to `tools/autoplay/defense_trace.gd`
  (it did not parse as first pushed).
- **Open:** For Alex 2, 3 and 7. Long has no duels and only a short bench.

## For Alex

Each is a choice, my pick, and how to undo it.

1. **Standard is the default.** New games and Quick start play it. My pick: yes. Undo: pick Quick on the new game screen, or for
   good `PaceData.DEFAULT = QUICK` in `data/pace.gd`.
2. **At Standard the path costs what it did; the spells cost about double.** A spell ritual is 20 research (was 15), a mastery 35 (20),
   a greater working 55 (25). Path first, the path is still yours around turn 12, and then the spells last until about turn 27
   instead of 22, so there is something to choose through the end of a game. I first made the Oath and the transformation dearer
   too, and that failed: the Crown won 58% of games of three (see "The cuts tried"). My pick: keep the path as it is. If you want
   the path slower anyway, that is Long (Oath 30, transformation 50), or edit Standard's row.
3. **Forts take as many recruits as before at Standard.** I built the other lever (a citadel 5 a turn instead of 8, a keep 3 instead
   of 4) and took it back out of Standard: in computer games it slowed nothing, because they seldom have gold for more, and it cost
   the Clans, the faction of many cheap bodies, 5 points (20% of games of three with it, 24% without). It would bind a rich
   player: at 130 gold a turn a capital and a keep would take 8 soldiers, not 12. My pick: off at Standard, on at Long, so you
   can feel it there. Undo or try: the "recruits" row of a preset in `data/pace.gd`.
4. **Pace did not make games longer, and I left it so.** The median computer game is 25 turns at Quick and 25 at Standard, decided
   around turn 15-16 at both. Length is set by the race for land (12 of 18 provinces), the map and the Free Holds, which is the
   maps lane's work. The one lever of mine that would stretch it is income, and less gold slows the first five turns, which you
   liked. Undo: nothing to undo; if you want it, it is one more row in the table (a province's gold).
5. **Research still comes from land:** 5 for the capital, 1 for each other province. It was already something you fight over, so I
   left it. No choice needed.
6. **Older saves load as Quick,** and a rematch keeps its game's pace.
7. **The Clans are one win under their band at Standard** (29 of 120, 24.2%; Quick 31, 25.8%). The pace did not cause it so much as
   find them at the floor. The land lane's Heavy Tithes proposal for their two weak builds is built and waiting for you
   (`RulerRules.tithed_clans = true`; +8 points at Quick). My pick: say yes to that one.
8. **Long is a place to try things, not a balanced game.** It has the dearer path and the tighter forts, both of which lean to the
   Crown. See "Long" under the bench.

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

Medians by turn (land / income / gold in hand after income / army at recruit prices):

| turn | Crown land / income / gold unspent / army | Clans land / income / gold unspent / army | Candlewake land / income / gold unspent / army | winner land / income / army / research a turn / nodes |
|---|---|---|---|---|
| 1 (120 games) | 2 / 25 / 31 / 60 | 2 / 21 / 22 / 66 | 2 / 17 / 20 / 97 | 2 / 21 / 70 / 6 / 0 |
| 3 (120 games) | 3 / 34 / 38 / 100 | 4 / 34 / 35 / 115 | 3 / 23 / 27 / 130 | 3 / 31 / 116 / 7 / 2 |
| 5 (120 games) | 4 / 45 / 48.5 / 160 | 4 / 34 / 35 / 165 | 4 / 33.5 / 39 / 180 | 4 / 41 / 176 / 8 / 3 |
| 8 (120 games) | 5 / 59 / 59 / 266 | 3 / 27 / 34 / 246.5 | 6 / 49 / 52 / 255 | 6 / 58 / 266 / 10 / 4 |
| 10 (120 games) | 5 / 63 / 65 / 342 | 3 / 27 / 34 / 311 | 6.5 / 52.5 / 55.5 / 331 | 6 / 60 / 342 / 10 / 5 |
| 12 (120 games) | 6 / 65.5 / 70 / 433 | 4 / 33 / 35 / 375 | 6 / 51 / 53.5 / 423 | 7 / 68 / 445 / 11 / 6 |
| 15 (114 games) | 6 / 70 / 75 / 570 | 4 / 35.5 / 39.5 / 459 | 6 / 49.5 / 54 / 550 | 7 / 71 / 587 / 11 / 8 |
| 20 (89 games) | 6 / 70 / 79 / 761 | 4 / 38 / 51 / 598 | 6 / 52 / 58 / 770 | 8 / 73.5 / 821.5 / 12 / 11 |
| 25 (66 games) | 6 / 71.5 / 83.5 / 1015.5 | 5 / 48.5 / 58 / 838 | 4.5 / 39.5 / 51 / 1038.5 | 9 / 94 / 1154 / 13 / 13 |
| 30 (43 games) | 5 / 60 / 70 / 1136 | 7 / 56 / 87 / 1000 | 4 / 44 / 52 / 1279 | 9 / 83.5 / 1286.5 / 13 / 13 |
| 35 (27 games) | 5 / 62 / 72 / 1475 | 5 / 49 / 72 / 1073 | 4 / 46 / 60 / 1704 | 8.5 / 77.5 / 1474 / 12.5 / 13 |
| 40 (19 games) | 7 / 80 / 86 / 1583 | 5 / 48 / 59 / 1150 | 5 / 47 / 60 / 1943 | 8.5 / 79.5 / 1726.5 / 12.5 / 13 |

## The target, and what the levers can reach

The director's steer: decided around turns 25-35, over by about 40, the last research landing in the final third, the first five
turns as brisk as today. What I aimed at, after the baseline:

| | today (Quick) | target for Standard | Standard, measured |
|---|---|---|---|
| first node; army at turn 5 | turn 2; 160-180 gold | the same | turn 2; 160-180 |
| transformation (computer) | turn 10-12 | first aim 13-15; after the tune, as today | turn 10-12 |
| path done, taken path first | turn 12 | first aim 15-17; after the tune, 12 | turn 12 |
| everything done, path first | turn 22 (73% of winners get there) | turn 27-30 | turn 27 (40% of winners) |
| median game; decided | 25 turns; turn 16 | about 30; 20-25 | 25 turns; turn 15 |
| games over 40 turns; at the cap | 18 of 120; 1 | few | 11 of 120; 3 |

**What the levers can and cannot reach.** Research price moves when research lands, and nothing else: games are no longer, and no
later decided. So "decided around 25-35" is not something this lane's levers deliver without slowing gold, and I did not slow gold
(For Alex 4). What Standard does deliver is the thing he named: research no longer runs out near the middle of the game.

## What was built

- **One table, `data/pace.gd`:** three presets, two levers.
  - *Research:* what a node costs, by its kind. Tier I nodes and tier I spells cost 10 at every pace, so the opening is the same.
  - *Recruits:* how many recruits a fort takes a turn, by its level. Only Long uses it (For Alex 3).
- **A game carries its pace** (`GameState.pace`). No pace means Quick, so every save, replay, fixture and test from before plays its old
  numbers; only a game at another pace saves the key. A player's view carries it too (the computer plans from its view).
- **Everything that quotes a number reads the game's pace:** the research phase, the research and queue forecasts, the path and magic
  panels, the fort's recruit limit and its refusal, the computer's research ETA and its recruiting, and the Codex (`RulesCodex.paced`
  rewrites every phrase that quotes a research price or a fort's recruits; a new page, "Pace of play", lists the three).
- **New game screen:** one picker on the seed's row, "Pace: Standard", a line a preset in its tooltip. Quick start plays Standard.
  A rematch keeps the game's pace.
- **The computer:** at a pace whose forts take fewer recruits (Long) it knows how many they take, and when slots, not gold, are what
  it is short of it picks by what a recruit adds for its slot. At Quick and Standard it picks exactly as before (at Quick, seeds
  1-6 replay the baseline row for row).
- **Bench:** `ASCENDANT_PACE=quick|standard|long`. `tools/autoplay/bench.sh` plays Standard unless told; the raw tools (`three_way.gd`,
  `pairs.gd`, the tests) play Quick unless told, so nothing recorded moves.
- **Tests:** `tests/test_pace.gd` (12).

| | tier I | tier II | Oath | transformation | spell I | ritual II | mastery | greater working III | whole tree | palisade / keep / citadel recruits |
|---|---|---|---|---|---|---|---|---|---|---|
| **Quick** (the game as it was) | 10 | 15 | 20 | 30 | 10 | 15 | 20 | 25 | 215 | 2 / 4 / 8 |
| **Standard** (default) | 10 | 15 | 20 | 30 | 10 | 20 | 35 | 55 | 285 | 2 / 4 / 8 |
| **Long** | 10 | 20 | 30 | 50 | 10 | 25 | 45 | 70 | 370 | 2 / 3 / 4 |

Pictures (`docs/cloud-run-1222-pace-shots/`): `1_new_game_pace_picker.jpg` (the picker, open), `2_research_long.jpg` (the research panel
at Long: every card and the road to each transformation at Long's prices), `3_codex_forts_long.jpg` (the Codex's fort page in a
game at Long: "a palisade 2, a keep 3, a citadel 4"). What is still wrong in them: the picker says "Pace: Standard" and nothing of what
that means until you hover; in a game nothing on the top bar says which pace you are playing (the Codex page does).

## The bench

Games of three: Noonfork, seeds 1-120, every system on, the land win on, Normal in every seat, no province defense. Duels: the
Twin Isle, the six seat orders, seeds 1-30 each (`bench.sh pairs`). Rows and full reports: `docs/bench-1222/pace/`.

| games of three | Quick | Standard |
|---|---|---|
| Crown / Clans / Candlewake wins | 35.8% / 25.8% / 37.5% | 36.7% / **24.2%** / 36.7% |
| median length; a quarter over; at the 60-turn cap | 25; 33; 1 | 25; 30; 3 |
| games over 40 turns | 18 | 11 |
| decided (median turn) | 16 | 15 |
| ends: land / last standing / cap | 110 / 9 / 1 | 112 / 5 / 3 |
| the winner's transformation; half the tree; everything | 11; 11; 22 | 11; 12; 27 |
| winners who finish the tree | 70% | 40% |
| path first: path done; everything | 12; 22 | 12; 27 |
| first fight with a rival (the winner) | turn 13 | turn 13 |
| army at turn 5 / 12 / 20 (winner) | 176 / 445 / 822 | 175 / 445 / 869 |
| gold left unspent before income, turn 20 (all seats, median) | 4 | 3 |
| same winner as Quick on the same seed | | 91 of 120 |
| problems (invariants, errors) | 0 | 0 |

| duels, 60 games a pair | Quick (`bench-1222/merged/pairs_shipped.md`) | Standard |
|---|---|---|
| Crown against Clans: Crown wins | 53% | 53% |
| Crown against Candlewake: Crown wins | 42% | 41% |
| Clans against Candlewake: Clans win | 37% (a miss of that bench's 40-60) | 45% |
| unfinished at turn 60 | 1 / 0 / 3 | 1 / **6** / 2 |
| median decisive game | 20 / 22 / 20 | 20 / 23 / 20.5 |

**Does a slower pace favour a faction?** Slower *spells* do not: every share is within two wins of Quick's. A slower *path* favours
the Crown strongly (below). Fewer recruits a fort favours nobody but costs the Clans.

**The Clans are one win under the band at Standard: 29 of 120 (24.2%), against 31 at Quick (25.8%).** They sat on the floor before
(the land lane's log says the same), and 2 wins in 120 is nothing a pace does; but 24.2 is under 25 and I am saying so. My tune was
spent on the Crown. The fix that exists is the land lane's Heavy Tithes proposal (For Alex 7).

**Six Crown against Candlewake duels do not end by turn 60 at Standard** (none at Quick). The greater workings come later, and those
two can sit behind their forts. It is 6 of 60; I have not chased it.

**The computer copes.** It leaves no more gold unspent at Standard than at Quick at any turn (table), 98-99% of seats reach their
transformation, and nothing stalls: games of three at the cap, 3 of 120.

### The cuts tried (rows in `docs/bench-1222/pace/tried/`)

One tune was allowed, and it went on the Crown. Taking the fort limit out afterwards is recorded here too.

| cut | Oath / transformation | ritual / mastery / greater working | forts | games | Crown | Clans | Candlewake | Quick's Crown on the same seeds |
|---|---|---|---|---|---|---|---|---|
| first | 35 / 60 (tier II 20) | 20 / 35 / 50 | 2 / 3 / 5 | 58 | 46.6% | 24.1% | 25.9% | 36% |
| second | 30 / 50 (tier II 20) | 20 / 30 / 45 | 2 / 3 / 5 | 48 | **58.3%** | 14.6% | 27.1% | 44% |
| the tune: the path as Quick | 20 / 30 | 20 / 35 / 55 | 2 / 3 / 5 | 120 | 38.3% | **20.0%** | 39.2% | 35.8% |
| **kept: and the forts as Quick** | 20 / 30 | 20 / 35 / 55 | 2 / 4 / 8 | 120 | 36.7% | 24.2% | 36.7% | 35.8% |

- **A dearer path leans to the Crown.** It puts the transformation at turn 14-17 instead of 10-12, and computer games are decided
  around turn 12-16. The Crown is paid by its tier I nodes (Market Charters); the Clans and the Candlewake by their Oath and
  transformation. Twelve games with only the research changed showed the same lean (Crown 6, Clans 4, Candlewake 1, where Quick
  gave 3, 2 and 6).
- **What was traded for the tune:** at Standard the path is as quick as ever, so "everything but the spells by turn 12" still holds.
  What changed is that the spells now last to the end of the game.
- **The fort limit did nothing for the pace and cost the Clans.** With a citadel at 5 and a keep at 3, bodies and army value were the
  same turn for turn as at Quick (31 games of the first cut: a seat has 55 bodies and 685 gold of army at turn 20 at Quick, 55.5 and
  705 with the limit): the computers seldom have gold for more recruits than that. The Clans, who buy many cheap bodies, went from 24.2% to 20.0%.

### Long

A short run only: 36 games of three (seeds 1-36), no duels. Rows: `docs/bench-1222/pace/long/`.

| | Quick, the same 36 seeds | Long |
|---|---|---|
| Crown / Clans / Candlewake wins | 36% / 28% / 36% | **50%** / **17%** / 31% |
| median length; decided | 25; 16 | 25; 19 |
| transformation (computer) | 10-12 | 13-15 |
| path first: path done; everything | 12; 22 | 16; 35 (a fifth of seats get there) |
| gold left unspent before income, turn 20 | 4 | 3 |

Long is what "everything but the spells by turn 12" literally asked for: the path lands on turn 16 and the tree is never finished
in a game of ordinary length. It is out of band, as the cuts above said it would be: the Crown wins half. The computer copes with
it (no gold piles up, 88-97% reach their transformation). It is in the picker so the slower path and the tighter forts can be felt;
it is not a game to judge the factions by. To make it balanced, the Clans' and the Candlewake's Oath and transformation would need
to pay earlier, or the Crown's tier I nodes later: a design question, not a pace number.

### Standard with Heavy Tithes for the Clans (the director's ask)

The land lane's proposal (`ASCENDANT_BUILDS=tithes`: the Clans' two weak builds also take Heavy Tithes), at Standard, the same 120
seeds. Rows: `docs/bench-1222/pace/standard-clans-tithes/`.

| | Standard | Standard, the Clans tithed |
|---|---|---|
| Crown / Clans / Candlewake | 36.7% / 24.2% / 36.7% | 34.2% / **34.2%** / 30.8% |
| median length; decided; over 40 turns; at the cap | 25; 15; 11; 3 | 26; 14; 13; 1 |
| Clans wins by build | | Beast-God Unbound 20 of 44, Clan Moot 11 of 37, Blood of the Fang 10 of 39 |

Everyone is in band. The Clans gain 10 points, the Crown gives 2.5 and the Candlewake 6. Research turns do not move. It is still off
here: it is Alex's call (For Alex 7), and the land lane's switch.

### Standard on Highnoon, the 28-province map, with Varied neutrals (the director's ask)

Played on a scratch merge of the neutrals lane (e0aaf19) into this branch, not pushed: `ASCENDANT_MAP3=highnoon
ASCENDANT_NEUTRALS=varied`, 60 games of three, seeds 1-60. Rows: `docs/bench-1222/pace/standard-highnoon-varied/`.

| | Noonfork (18), Standard | Highnoon (28), Varied, Standard |
|---|---|---|
| median length; a quarter over; longest; at the cap | 25; 30; 60; 3 of 120 | **31**; 39; 55; 0 of 60 |
| games over 40 turns | 9% | 18% |
| decided (median turn) | 15 | 17 |
| Crown / Clans / Candlewake | 36.7% / 24.2% / 36.7% | **53.3%** / **15.0%** / 31.7% |
| ends: land / last standing | 112 / 5 | 49 / 11 |
| the tree the winner holds at the end (median) | 12 of 13 | 13 of 13; 89% of winners finish it |
| path first: path done; everything | 12; 27 | 11; 24 |
| battles a game (median) | 20 | 33 |
| turns with no battle anywhere, in the last third | 53% | 38% |
| neutral land nearly gone (2 provinces or fewer free) | turn 8 | turn 27 (and in only 71% of games) |
| the winner holds half the map; is within 2 of the land win | turn 15.5; 17 | turn 23; 26 |
| the first capital falls | turn 22, in 48% of games | turn 22, in 77% |

- **How close to 40:** 31 turns, nine short. It is a better game on the way: half again as many battles, fewer dead turns at the end,
  no game stuck at the cap.
- **It is not balanced:** the Crown wins over half and the Clans 15%. I have no Quick row on this map, so I cannot say the pace does
  it; on Noonfork the pace moved nobody. That is the neutrals lane's to settle.
- **More land is more research.** On 28 provinces the winner finishes the whole tree at Standard by turn 24 of 31. On this map
  Standard's spells are too cheap again; Long's spell prices (25 / 45 / 70) or the tech-tree lane's deeper tree is what fits it.
- **Which one lever closes the gap.** I tried the land share: three quarters (21 of 28) instead of two thirds, 30 games. Median 34.5
  turns against 31 on the same seeds, so +3.5; but the decided turn does not move (17.5 both), turns with no battle in the last
  third go from 40% to 43%, and 2 of 30 games reach the cap. It buys mop-up, not contest. The contest ends at turn 17 on both maps,
  whatever their size: a leader, once ahead on land, stays ahead. What would move that is something that drags on the leader
  (upkeep, levies on fresh conquests), which are the harvest and province-defense lanes' rules, not the map's size. Of the three
  named: **the land share is the cheapest and the only one measured, and it gets to about 35**; stronger neutrals would add turns
  against neutrals, who already last to turn 27; income I was told to leave alone. None of the three alone reaches 40 with the
  extra turns being good ones.

### Highnoon: is it the map or the pace, and does the Clans' fix carry (the director's second ask)

Same scratch merge (neutrals e0aaf19), same 60 seeds, Varied neutrals. Rows: `docs/bench-1222/pace/quick-highnoon-varied/` and
`standard-highnoon-varied-clans-tithes/`.

| Highnoon, Varied | Quick | Standard | Standard, the Clans tithed |
|---|---|---|---|
| Crown / Clans / Candlewake | **55.0%** / 25.0% / 20.0% | **53.3%** / 15.0% / 31.7% | 41.7% / 31.7% / 26.7% |
| median length; over 40 turns; at the cap | 31.5; 10; 0 | 31; 11; 0 | 32; 8; 0 |
| decided (median turn) | 22 | 17 | 19 |
| battles a game; no-battle turns in the last third | 32.5; 37% | 33; 38% | 33.5; 36% |
| path first: everything done; winners who finish | turn 20-21; 98% | turn 24-26; 89% | |
| Crown wins from seat 1 / 2 / 3 | 11 / 12 / 10 | 12 / 11 / 9 | 7 / 7 / 11 |

- **It is the map, not the pace.** The Crown wins 55% at Quick and 53% at Standard. Length is the same too (31.5 and 31).
- **It is the Crown, not its corner or its seat.** The neutrals lane's `tools/balance/land_fairness.gd` gives the three corners the
  same numbers (capitals 6-6-6 apart, 3 moves to a Noonmark, 41 gold within two moves under strength 10, the same easiest first
  step), each faction always starts in its own corner, and the Crown wins as often from every place in the turn order.
- **What the pace does on this map is move wins between the other two:** Clans 15 and Candlewake 12 at Quick, 9 and 19 at Standard.
  40 of 60 seeds keep their winner, so this is within what reshuffling does, but it points the same way as Noonfork's two-win slip.
- **The decided turn is 22 at Quick and 17 at Standard** here. I do not have an explanation I would stand behind; it is a median of 60.
- **The Clans' fix carries:** 15.0% to 31.7%. It takes the Crown from 53.3% to 41.7%, still a win or two over the band, and leaves
  the Candlewake at 26.7%. A comparison row: Alex has since chosen a different Clans buff (healing after a won battle).

### Where the Crown's gold comes from (the director's third ask)

The trace now records each seat's income by part every turn. Highnoon, Varied neutrals, Standard, 30 games (scratch merge of
neutrals e0aaf19; rows `docs/bench-1222/pace/income-parts/`); Noonfork's 12 SMOKE games say the same. Means, gold a turn.

| Highnoon, turn 10 | Crown | Clans | Candlewake |
|---|---|---|---|
| provinces held | 6.7 | 6.3 | 6.5 |
| **income** (a province) | **71.6** (10.6) | **49.8** (7.9) | **53.2** (8.2) |
| the capital's 12 | 12.0 | 12.0 | 12.0 |
| the other provinces' own income (each) | 38.5 (6.7) | 34.6 (6.5) | 36.9 (6.7) |
| Heavy Tithes, +2 a province | 8.9 | 0 | 5.4 |
| path nodes | 10.2 | 3.2 | 0.2 |
| Royal Court | 2.0 | | |
| the Wake | | | -1.4 |

| | Crown | Clans | Candlewake |
|---|---|---|---|
| turn 5: income; tithes; path; court; Wake | 47.0; 6.4; 0.6; 2.2; - | 39.1; 0; -0.3; -; - | 32.9; 3.4; 0; -; -4.5 |
| turn 20: income; tithes; path; court; Wake | 95.4; 11.7; 15.7; 1.4; - | 48.8; 0; 5.4; -; - | 70.7; 7.4; 2.8; -; -1.5 |

- **It is not the land.** A province the Crown holds pays what a province anyone holds pays (6.5-6.7), and at turn 10 all three hold
  the same number. So it is not what the starting army lets it take.
- **It is three things stacked on every province:** Heavy Tithes (two of the Crown's three builds carry it; none of the Clans', one
  of the Candlewake's), its path (Market Charters at tier I, then Tithe of Light or Deep Mines with the Oath: 10 gold by turn 10,
  16 by turn 20), and Royal Court. Together 21 gold a turn at turn 10 against the Clans' 3 and the Candlewake's 4.
- **By build, the Crown at turn 10:** Regent's Court 78 (tithes 14.6), Iron Crown 74 (tithes 12.7, court 2), Warrior King 62 (no
  tithes, court 4.4). The Candlewake's one tithed build earns 70 against 45 for the other two.
- **The Candlewake start in a hole:** the Wake costs them 4.5 a turn at turn 5, before their Oath turns it.
- **To stand level at turn 10** a Clans province would need about 2.7 more gold (3.5 counting their slightly smaller land) and a
  Candlewake province about 2.4. Heavy Tithes on the Clans' two weak builds is +2 on two builds in three, about half of it.
  Level gold is not level odds, though: on Noonfork the gap is the same (11.8 a province against 8.2 and 7.6) and the game is in
  band, because the Clans' soldiers are cheaper and the Candlewake raise theirs. What changes on 28 provinces is that everything
  paid per province grows with the map and the capital's flat 12 does not.

### Big maps: two candidate fixes (the director's last ask)

Both are switches of the bench only, off as the game ships, with tests (`tests/test_big_map_proposals.gd`):
`ASCENDANT_TITHES=flat5` (**A**: Heavy Tithes and Tithe of Light pay in full on a faction's first five provinces and half beyond;
Royal Court is a flat sum where the King stands, so there was nothing to flatten) and `ASCENDANT_WAKE=free6` (the Wake costs the
Candlewake no gold before turn 6). **B** is the Clans' two weak builds tithed (the land lane's switch) with the free Wake.
Highnoon: 60 games, Varied neutrals, Standard, the scratch merge. Noonfork: 30 games on this branch. Rows and the tool's own lines:
`docs/bench-1222/pace/big-map/`, `balance-cache/`.

**How far to trust these:** a share of 60 games is known to within 12 points, and two rows of 60 differ for real only beyond 17.
A share of 30 is known to within 17.

| Highnoon, 60 games | Crown / Clans / Candlewake | income a province at turn 10 | at turn 20 | median; decided | rival battles; quiet late turns |
|---|---|---|---|---|---|
| as it is | 53 / 15 / 32 | 10.7 / 7.9 / 8.1 | 10.8 / 8.6 / 8.6 | 31; 17 | 11; 38% |
| **A** flat tithes | 58 / 12 / 28 | 10.4 / 7.9 / 8.0 | 10.3 / 8.6 / 8.5 | 33.5; 22 | 11; 37% |
| the Clans tithed (earlier row) | 42 / 32 / 27 | 10.8 / 9.2 / 8.0 | 10.8 / 10.1 / 8.6 | 32; 19 | 12; 36% |
| **B** the Clans tithed, the Wake free to turn 6 | 47 / 32 / 22 | 10.8 / 9.1 / 8.0 | 10.7 / 10.0 / 8.7 | 32; 21.5 | 12; 37% |
| **A** and the free Wake | 43 / 32 / 22 | 10.5 / 7.9 / 7.9 | 10.5 / 8.5 / 8.3 | 31; 21 | 10; 40% |

| Noonfork, 30 games | Crown / Clans / Candlewake | median; decided |
|---|---|---|
| as it is | 33 / 27 / 37 | 24.5; 16 |
| A | 50 / 27 / 23 | 25.5; 16.5 |
| B | 33 / 40 / 27 | 28; 18 |
| A and the free Wake | 40 / 27 / 33 | 25; 13.5 |

- **A does almost nothing, because it trims almost nothing.** Holding 7 provinces at turn 10 and 9 at turn 20, "half beyond five"
  takes 2 gold a turn from the Crown at turn 10 and 6 at turn 20, of 70 and 100. The Crown's share does not fall. To bite it would
  have to start at three provinces or take in the terrain payers too (Market Charters, Deep Mines), which are the larger half
  of the Crown's path gold. I did not run that.
- **Tithing the Clans works on the big map too:** 32% in both rows that have it, 9.1 gold a province instead of 7.9.
- **The free Wake does not help the Candlewake:** 22% in both rows that have it, 27-32% in the rows without. Their income at turn 10
  is the same either way; four gold a turn for five turns is not what holds them back here.
- **With the Clans mended, the Crown is still at 42-47% and the Candlewake are the low ones.** Nothing here fixes that.
- **The rows scatter as much as the fixes move.** The last row has no Clans fix at all and shows the Clans at 32%, against 15% and
  12% in the two other rows without one. That is 60 games doing what 60 games do. Only "the Clans tithed" is seen twice.
- **Noonfork** stays in band under B. Under A the Crown reads 50% of 30, which at 30 games cannot be told from 33%.
- **Stale-game warning:** none of these trees has the Clans' mend-on-a-win, upkeep, resting, levies, or research priced by map
  size. Each of those moves the same numbers.

### The game Alex plays tomorrow: the CHECK tier on the integration branch

`claude/ascendant-play-1222` at ab5dbedd, in a local worktree (nothing pushed to it), as a new game starts there: Standard, resting
and mending on (with the Clans' "the pack feeds"), hired commanders on (`--rules "ASCENDANT_OFFICERS=1"`), levies and upkeep off,
Free Holds. 30 games a map, 10 minutes. Rows: `docs/bench-1222/pace/play-branch-check/`.

| | Crown / Clans / Candlewake | 95% range of each | median; decided | rival battles; quiet late turns | income a province, turn 10 | turn 20 |
|---|---|---|---|---|---|---|
| Noonfork, 30 | 37% / 37% / 23% | 22-54 / 22-54 / 12-41 | 27; 18 | 8; 50% | 11.2 / 8.7 / 8.0 | 11.0 / 8.6 / 8.9 |
| Highnoon, 30 | 40% / 37% / 23% | 25-58 / 22-54 / 12-41 | 32; 23 | 13; 36% | 10.7 / 7.8 / 7.9 | 11.0 / 8.1 / 8.6 |
| **pooled, 60** | **38% / 37% / 23%** | 27-51 / 26-49 / 14-35 | 30.5; 20 | 10; 43% | | |

- **The Crown is at 38% pooled, under the 45% the director set as the line, so the stronger flatten (A2) was not built or run.**
- **The Clans are mended, on both maps, and without more gold:** a Clans province still pays 7.8-8.7 against the Crown's 11. The
  heal and the commanders did it, not income. Level gold was never the thing to chase.
- **The Candlewake are now the low ones:** 7 of 30 on each map. 14 of 60 is a range of 14-35%, so it may be nothing; it is the
  share to watch in the integration lane's FULL run.
- **It is a longer, later game than this lane's baseline:** Highnoon is decided on turn 23 here (17 on my tree) and Noonfork on
  turn 18 (15), with more fights between rivals (8 and 13 a game against 5 and 11). One game of 60 reached the turn cap.

### The 120-game row on the integration head: are the Candlewake really low?

`claude/ascendant-play-1222` at 89d41cb6 (the Clans' commanders back at their design prices), in a local worktree, nothing pushed to
it, as a new game starts there (`--rules "ASCENDANT_OFFICERS=1"`, Free Holds). The head moved to c11f5722 while this ran; the row is
of 89d41cb6. 240 games, 37 minutes on the clock, 130 process-minutes. Rows: `docs/bench-1222/pace/play-branch-120/`.

| | Crown | Clans | Candlewake | median; decided; at the cap | rival battles; quiet late turns | the turn-12 land leader wins |
|---|---|---|---|---|---|---|
| Noonfork, 120 | 36.7% (29-46) | 28.3% (21-37) | 32.5% (25-41) | 25; 16; 3 | 6; 52% | 53% |
| Highnoon, 120 | 40.8% (32-50) | 30.0% (23-39) | 29.2% (22-38) | 31; 20.5; 0 | 10; 41% | 42% |
| **pooled, 240** | **38.8%** (33-45) | **29.2%** (24-35) | **30.8%** (25-37) | 28; 18; 3 | 8; 46% | 47% |

| pooled | Crown | Clans | Candlewake |
|---|---|---|---|
| income a province, turn 10 (provinces held) | 11.1 (6.1) | 8.3 (5.3) | 8.2 (6.5) |
| income a province, turn 20 | 11.2 (7.3) | 8.5 (6.4) | 8.6 (7.0) |
| all its armies together at their largest: gold, bodies (median game) | 1,109; 73 | 842; 68 | 1,014; 99 |
| on Highnoon alone | 1,452; 89 | 995; 86 | 1,193; 125 |

- **The Candlewake are not low. The 23% of 60 was luck:** 74 wins of 240, 30.8%, and inside the band on each map.
- **Everyone is in band pooled.** The one mark outside is the Crown at 40.8% on Highnoon, a win over the edge, which 120 games
  cannot tell from 40.
- **The Crown still earns a third more a province** (11 against 8.3) and fields the dearest armies, and wins 39%. Gold was not it.
- "Largest army" here is all of a faction's armies together at their peak, at recruit prices; the rows do not split armies.
- No problems in 240 games; 3 Noonfork games reach the turn cap.

### The duel twin: 120 duels a pairing on the integration head, with the seat split

`claude/ascendant-play-1222` at ab217c77, local worktree, nothing pushed to it; the Twin Isle, a new game's defaults (hired
commanders on, Standard). Seats swap every other game, so each faction sits first in 60. 360 duels, 111 process-minutes (10, 25 and
20 s a duel). Rows and the full lines: `docs/bench-1222/pace/play-branch-duels/`. Ranges are 95%.

| pairing | decisive; unfinished; median turns | first-named wins | when it sits first | when it sits second | the first seat wins | seeds 1-60 / 61-120 |
|---|---|---|---|---|---|---|
| Crown v Clans | 120; 0; 22 | **40%** (32-49) | 42% (30-54) | 38% (27-51) | 52% (43-60) | 45% / 35% |
| Crown v Candlewake | 117; 3; 23.5 | **55%** (46-63) | 67% (54-78) | 42% (31-55) | 62% (53-71) | 65% / 44% |
| Clans v Candlewake | 117; 3; 24 | **63%** (54-71) | 55% (42-67) | 71% (59-81) | 42% (33-51) | 63% / 63% |
| all three | 354 | | | | **52%** (47-57) | |

- **Are the Candlewake under 40?** Against the Crown, no: 45% (37-54). Against the Clans they read 37% (29-46): under, but the range
  reaches 46, so 120 duels do not settle it. What is clearer is the other side of that row: **the Clans win 60% of their duels with
  the Crown and 63% with the Candlewake**, the top edge of the duel band and over it, in a game where they are 29% of games of three.
- **Is the first seat an advantage? Not in general:** 52% of 354 (47-57). Pair by pair it points both ways: the first seat wins
  62% of Crown v Candlewake and 42% of Clans v Candlewake.
- **Crown v Candlewake does depend on the seat in these 120** (the Crown 67% first, 42% second, 25 points), which is what the
  commanders lane saw in 60. But the same pairing differs by 21 points between seeds 1-60 and 61-120, and both halves hold each
  seat equally often. A gap that large appears with no cause at all in this pairing, so I will not call the seat effect real.
  The other two pairings show 4 and 16 points by seat.
- No problems in 360 duels; 6 unfinished at turn 60, all with the Candlewake.

## The balance ledger (Alex, 12-23: "make sure that we're tracking all this data over time")

`balance-ledger/ledger.jsonl`, with its README beside it. One line for every row of games: when, the code, the branch, the map and
seeds, every `ASCENDANT_` switch, the game's own flags (read from the game's saved state, so a flag a lane adds later is
recorded without anyone touching the tool), then wins by faction and by seat, length, decided turn, battles, who fell first, the
turn-12 leader, land and income at turns 10 and 20, problems. Schema version 1.

- **It writes itself:** `tools/balance/check.py` appends a line a map and a line a duel pairing on every run; a run on uncommitted
  game code says `dirty` in its line; the same games on the same code are not written twice. A lane's own recorder:
  `tools/balance/ledger.py add ROWS.jsonl --map ... --rules "..."`.
- **Backfilled:** 142 lines, 7,864 games, from every `.jsonl` under `docs/bench-1222/` and `balance-cache/` on the pace, play,
  harvest, commanders, provdef, techtree and neutrals branches, each file once, marked `backfilled`. Conditions are only what is
  certain: what the rows say, the switches a `balance-cache` folder is named after, and for this lane's own folders what this log
  states. Everything else is "unknown" and the line names its folder, whose meaning is in that lane's log. Two files were skipped
  (the harvest lane's battle traces: no seat list); `pairs.gd`'s `.json` duel files are not read.
- **The reader:** `tools/balance/ledger_report.py --by map|day|players|branch|pace|officers|ASCENDANT_X ... --where key=value`, or
  `csv` for a spreadsheet. Every share comes with its games and its 95% range; a set of games filed twice is counted once.
- **Tests:** `tools/balance/test_ledger.py` (5), run by the suite through `tests/test_balance_ledger.gd`.
- **Merging:** the file merges by union (`.gitattributes`), so two lanes appending never conflict.

Example, everything on record for games of three, by map (`--by map --where players=3`):

| map | rows | games | Crown | Clans | Candlewake | median turns | unfinished | problems |
|---|---|---|---|---|---|---|---|---|
| highnoon | 21 | 1021 | 46% of 1021 (43-49) | 28% of 1021 (25-31) | 25% of 1021 (23-28) | 31.9 | 8 | 0 |
| noonfork | 72 | 4179 | 40% of 4179 (39-42) | 23% of 4179 (22-24) | 35% of 4179 (34-37) | 25.8 | 66 | 9 |
| unknown | 37 | 1644 | 39% of 1644 (37-41) | 21% of 1644 (19-23) | 38% of 1644 (35-40) | 25.3 | 29 | 1927 |

Shares are of the games that faction played, with the 95% range. "median turns" is the rows' medians weighted by their games.

And one condition on one map (`--by ASCENDANT_OFFICERS --where map=highnoon`): "-" is a line that records its switches and did not
set this one, "unknown" a backfilled line that records none.

| ASCENDANT_OFFICERS | rows | games | Crown | Clans | Candlewake | median turns | unfinished | problems |
|---|---|---|---|---|---|---|---|---|
| - | 6 | 330 | 48% of 330 (43-54) | 26% of 330 (21-31) | 25% of 330 (20-30) | 32.2 | 3 | 0 |
| 1 | 4 | 240 | 40% of 240 (34-46) | 34% of 240 (28-40) | 26% of 240 (21-32) | 31.3 | 0 | 0 |
| unknown | 11 | 451 | 47% of 451 (42-51) | 27% of 451 (23-31) | 25% of 451 (21-29) | 32.1 | 5 | 0 |

Shares are of the games that faction played, with the 95% range. "median turns" is the rows' medians weighted by their games.

What these tables are not: a verdict. They pool every rule variant anyone tried that day; the 37 "unknown" rows are tech-tree,
province-defense and harvest trials whose rows do not say their map; and the 1,927 "problems" there are those lanes' own
invariant counts in trial builds, as their rows record them.

### Duels in the ledger (12-23, the director's last gap)

Worked from the play branch's head (this branch now holds `claude/ascendant-play-1222` at 7aa2dd32 and the neutrals lane's one
correcting ledger line; nothing else rides along: tools, data and this log only).

- **The raw duel files were never committed by anyone.** `pairs.gd`'s `.json` results stayed on the lanes' machines; what the
  repositories hold is its report, a table a pairing with the two seat orders. So the ledger now reads **those reports**
  (`ledger.duel_report_results`): one line a pairing, `from_report: true`, players 2, the seat split kept. Wins are whole numbers
  only where the rounded share fits exactly one count of the decisive games (at 30 a seat order it always does); otherwise the
  share is kept as reported and the wins are null. What a report does not hold (every game's length, decided turn, battles, the
  problems of one pairing) is null. `median_decisive_turns` is the report's own figure.
- **Backfilled: 40 pairing lines, 2,400 duels,** from every pair-matrix report under `docs/bench-1222/` on the seven branches.
  This lane's own 360 duels of the play branch were already in (they were recorded as game rows, not reports).
- **The map of a duel report is "unknown" unless it is certain:** the report's heading does not name the map. It is `isle` for
  this lane's report (its log says the Twin Isle) and the commanders lane's `pairs_twin_isle.md` (its name), and the neutrals
  lane's three `duels-medium` reports carry `land: generated, land_size: medium` with the map itself unknown, since the land
  family's id is nowhere stated. The other 31 pairing lines keep "unknown" with their folder named.
- **Maps of the 37 unknown-map lines of games of three:** added where a lane's log says it outright, as correcting lines (the
  ledger is append-only; the reader uses a later line whose note starts with "corrects"): the 24 tech-tree lines ("Games of
  three, Noonfork, Standard ... Rows and reports: docs/bench-1222/techtree/") and the 6 `provdef/trace/` lines ("One map:
  Noonfork ... each row played through the tracer"). The neutrals lane corrected its own. Still unknown, because no log states
  it: 4 lines of `harvest/before-last-merge/`, 2 at the root of `docs/bench-1222/`, 1 of `provdef/trace-first-ai`.

Every duel on record, by map (`--by map --where players=2`):

| map | rows | games | Crown | Clans | Candlewake | median turns | unfinished | problems |
|---|---|---|---|---|---|---|---|---|
| isle | 16 | 1260 | 50% of 840 (47-54) | 56% of 840 (53-59) | 41% of 840 (37-44) | 23.1 | 25 | 0 |
| unknown | 34 | 2040 | 50% of 1260 (47-52) | 46% of 1320 (43-49) | 51% of 1500 (48-53) | 22.5 | 43 | - |

Shares are of the games that faction played, with the 95% range. "median turns" is the rows' medians weighted by their games (a duel report gives the median of its decisive games). In duels a share is of all games played, unfinished ones included.

On the Twin Isle by hired commanders (`--by ASCENDANT_OFFICERS --where players=2 --where map=isle`):

| ASCENDANT_OFFICERS | rows | games | Crown | Clans | Candlewake | median turns | unfinished | problems |
|---|---|---|---|---|---|---|---|---|
| - | 4 | 360 | 53% of 240 (47-60) | 48% of 240 (41-54) | 44% of 240 (38-50) | 23.1 | 13 | - |
| 1 | 9 | 720 | 49% of 480 (44-53) | 61% of 480 (56-65) | 39% of 480 (34-43) | 23.1 | 7 | 0 |
| unknown | 3 | 180 | 50% of 120 (41-59) | 53% of 120 (44-62) | 42% of 120 (34-51) | 23.0 | 5 | - |

Shares are of the games that faction played, with the 95% range. "median turns" is the rows' medians weighted by their games (a duel report gives the median of its decisive games). In duels a share is of all games played, unfinished ones included.

In a duel table each faction's share is of the duels it played, against either rival, unfinished ones included; the pairing
itself is each line's `label`.

## Merged

Merged into this branch on 12-23, after their pushes: `claude/ascendant-announce-1222` (dab6671: the research queue, the announcement
panels), `claude/ascendant-provdef-1222` (a65e7db: province levies) and `claude/ascendant-commanders-1222` (0585407: its design page).

- Province defense and the pace both add a game flag in the same five places; both kept.
- The research queue's forecast (`Forecast.research_plan`) now adds up the game's pace; `tests/test_pace.gd` holds it.
- The bench in this log plays **without** province defense (that lane's bench switch is `ASCENDANT_DEFENSE=1`), so the pace's numbers
  are the pace's alone. New games in the app have both.
- **Not merged: what those lanes pushed afterwards.** By the end of this run harvest had 19 new commits (healing, the fort wait,
  upkeep), commanders 21, province defense 12, announce 5, and two lanes had started (`claude/ascendant-neutrals-1222`,
  `claude/ascendant-techtree-1222`). A trial merge of the four conflicts in 14 files, several of them between those lanes rather
  than with this one (`rules/game_state.gd`, `rules/fog_rules.gd`, `rules/save_game.gd`, `rules/turn_resolver.gd`, `ai/ai_player.gd`,
  `tools/autoplay/simulator.gd`, `tools/faction_audit.gd`, `ui/game_screen.gd`, `ui/new_game_screen.gd`, `ui/path_view.gd`,
  `ui/chronicle/chronicle_model.gd`). That is one integration job for whoever brings the evening together, not a fifth copy of it
  here; and this lane's bench would not describe the result anyway (upkeep changes gold).
- **For whoever merges:** the pace touches other code in exactly two calls. A new caller of `AscensionRules.node_cost` passes the
  pace of the state it reads (`state.pace`), and so does a new caller of `SiegeRules.recruit_limit`; a screen with no state passes
  `PaceData.shown`. A new kind of research node needs a price in every row of `data/pace.gd`
  (`tests/test_pace.gd::test_every_pace_prices_every_node_and_fort` fails until it has one; unpriced, it costs its own cost at
  every pace). A new game flag goes beside `pace` in the same five places province defense's did.
- **The tech-tree lane started from this branch at d6ad72c,** when Standard still had the fort limit (5 / 3 / 2). Its baseline is of
  that Standard. Today's Standard has Quick's forts.

## Found on the way

- **A view that does not load.** In about 30 of the 120 baseline games the log has "FogRules.view_state: the view of X does not load:
  Province 'P' holds armies of its owner and of another faction, but no siege is recorded there", on a52f85e, before any change of
  mine. The game goes on (the simulator skips that seat's forecast for the turn). Not this lane's; whoever owns fog and sieges
  should look.
