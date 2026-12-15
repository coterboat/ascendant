# A game with every system on runs a median of 20 turns (the brief aims at 10-16)

**What a player sees:** a two-player game against the computer, with independents, rulers, paths, sieges, magic and fog on (every game
the screens make), runs about 20 turns before someone wins; Candlewake games run longer (23-25). Newcomer rounds ended on turns 16 to
34, and round 6's game of three had no winner by turn 40.

**Evidence:** `tools/autoplay/pairs.gd -- --seed 1 --games 30` (seeds 1-30, both seat orders, presets pooled): Crown-Clans median 20,
Candlewake-Crown 25, Candlewake-Clans 23. Three-way games on Noonfork: median 29-32 turns. The run log 12-10 (W5 restated).

**What would shorten it (each needs the owner):** faster sieges (walls fall a turn sooner, or a storm's odds rise each turn of siege);
a capital that falls with fewer turns of siege; more gold a turn so armies grow faster; a victory by holding a share of the land for
N turns. **What it costs:** any change to rules that two-seat Crown-Clans games use moves `cw0_legacy_digests`, `main_records` and
`m5_base_records`, which must be re-recorded in the same commit with proof, and changes the feel the newcomer rounds praised (the
siege flow). A change gated to games of three (e.g. a land-share win) leaves two-seat games byte for byte as they are.

**Suggested first step:** a land-share victory for games of three only (hold half the provinces for 3 turns), measured with
`tools/autoplay/three_way.gd`; for two-seat games, the owner's call between faster sieges and leaving it.

playtest: start a game with the screens' defaults and count the turns to a winner; with the change, it ends in 16 or fewer more often
than not.

## 12-11: baseline and diagnosis (phase 1; nothing in the game changed)

Scope from the director (option b): the byte gates stay frozen, so a later try may change only games with the Candlewake or games of
three; two-seat Crown-Clans games stay byte for byte. This section measures; it tries no lever.

**Runs** (all on eebd99a, Godot 4.5.1, computer at Normal in every seat, every system on): `tools/autoplay/pairs.gd -- --seed 1 --games 30`
(run as three `--only` processes, one per pair, `--save` kept), `tools/autoplay/three_way.gd -- --games 60 --seed 1 --jsonl` then
`--report`, and the new `tools/autoplay/length_diag.gd` on the same seeds and seat orders (all 180 two-seat games and all 60 three-way
games). length_diag only reads the game through the simulator's `on_plan` hook: its turns and winner matched pairs.gd's saved results
in 180 of 180 games and three_way.gd's rows in 60 of 60. Problems: 0 in every pairs.gd cell; three_way.gd 0 violations, 0 errors (the
known noise lines appeared: the Forecast.research Nil, a log_wick_recruits Nil, and FogRules "no siege is recorded there").

### Baseline: game length (turns; quantiles linear)

| pair / seat order | games | decisive | draws | unfinished | q25 | median | q75 | q90 | min-max | decisive at 16 or fewer |
|---|---|---|---|---|---|---|---|---|---|---|
| Crown > Clans | 30 | 29 | 0 | 1 | 14 | 20 | 27 | 34.2 | 12-46 | 11/29 (38%) |
| Clans > Crown | 30 | 30 | 0 | 0 | 18 | 19.5 | 22 | 27.1 | 11-34 | 4/30 (13%) |
| **Crown-Clans** | 60 | 59 | 0 | 1 | 16.5 | 20 | 25 | 30.2 | 11-46 | 15/59 (25%) |
| Crown > Candlewake | 30 | 30 | 0 | 0 | 18.2 | 24.5 | 33.8 | 44.4 | 11-51 | 6/30 (20%) |
| Candlewake > Crown | 30 | 30 | 0 | 0 | 18.2 | 21.5 | 31 | 42.4 | 12-55 | 4/30 (13%) |
| **Crown-Candlewake** | 60 | 60 | 0 | 0 | 18 | 22 | 33.2 | 44.2 | 11-55 | 10/60 (17%) |
| Clans > Candlewake | 30 | 29 | 0 | 1 | 17 | 20 | 25 | 41 | 13-59 | 5/29 (17%) |
| Candlewake > Clans | 30 | 28 | 0 | 2 | 19 | 20 | 27.8 | 34.8 | 13-53 | 3/28 (11%) |
| **Clans-Candlewake** | 60 | 57 | 0 | 3 | 18 | 20 | 27 | 39.4 | 13-59 | 8/57 (14%) |
| **Three-way, Noonfork** | 60 | 59 | 1 | 0 | 24 | 31 | 40.5 | 46.2 | 11-58 | 2/59 (3%) |

Decisive games only; an unfinished game ran to the cap (60). pairs.gd's own medians agree (20 / 22 / 20); C3 passes for Crown-Clans
(Crown 53%) and Crown-Candlewake (Crown 42%) and misses for Clans-Candlewake (Clans 37%). The ticket's 25 and 23 for the Candlewake
pairs are not what eebd99a measures: 22 and 20. Three-way: the first faction out fell on turn 19 at the median (q25 15, q75 25), and
the last two took 8 more turns (q25 6, q75 16).

### Where the turns go

Every turn of a game gets one phase, read at each turn's start: **marching** (before the first siege of a seated rival's fort; it
includes **contact**, the turns before the first battle between two seated factions), **besieging** (a rival siege standing, or begun
that turn), **last capital** (a faction that goes on to lose had its last field army destroyed and nothing outside its capital, up to
its fall), **stalemate** (the rest after the first rival siege: no siege standing, nobody down to its capital). Decisive games; median
(q25-q75, q90).

| group | contact | marching | besieging | last capital | stalemate | length |
|---|---|---|---|---|---|---|
| Crown-Clans | 10 (7-13, 19.4) | 11 (8-15, 17.2) | 4 (2.5-6, 8.2) | 0 (0-0, 5) | 2 (0-5, 13) | 20 |
| Crown-Candlewake | 8 (6-14, 20) | 12 (7-16.2, 21.1) | 4 (2-9.2, 12.1) | 0 (0-0, 0) | 3 (0-11.2, 20.1) | 22 |
| Clans-Candlewake | 11 (7-14, 17) | 16 (13-18, 22) | 3 (0-4, 6) | 0 (0-0, 0) | 0 (0-7, 17.8) | 20 |
| Three-way | 10 (8-14, 16.2) | 14 (12-16.5, 20.2) | 7 (4-9.5, 14.2) | 0 (0-0, 1) | 10 (5.5-17, 21.4) | 31 |

**What makes a game long** (mean turns of each phase in the games over 16 minus the games at 16 or fewer, as a share of the
difference in length):

| group | games > 16 / <= 16 | length gap | marching | besieging | last capital | stalemate |
|---|---|---|---|---|---|---|
| Crown-Clans | 44 / 15 | 9.8 | 26% | 25% | 5% | 45% |
| Crown-Candlewake | 50 / 10 | 14.4 | 29% | 28% | 4% | 39% |
| Clans-Candlewake | 49 / 8 | 12.0 | 39% | 16% | 6% | 39% |
| Three-way | 57 / 2 | 19.7 | 3% | 38% | 2% | 57% |

(Three-way: only 2 games at 16 or fewer, so its split is weak; in its games over 16 the mean phases are marching 14.0, besieging 7.5,
last capital 0.4, stalemate 11.2.)

**Sieges.** A siege of a capital is short: median 2-3 turns, q90 3-4, at most 4-7, in every group. The walls are not where the turns go.
Games hold several: rival sieges begun per game, median 1 (Crown-Clans), 2 (Crown-Candlewake), 1 (Clans-Candlewake), 3 (three-way).
Capital sieges that did not end in a capture: Crown-Clans 21 of 83 broke off with no siege end in the log ("running": the besieger left)
and 21 were lifted (12 lost at the breach, 6 by a sally, 2 by a failed storm, 1 by relief); Crown-Candlewake 61 of 103 broke off, 18
lifted; Clans-Candlewake 25 of 60 broke off, 12 lifted; three-way 48 of 105 broke off, 21 lifted. The turns between those sieges are the
stalemate.

**The loser's last army.** Losers rarely lose a field army and then wait: last capital is 0 at the median everywhere (7, 5, 4 and 7
falls in all). Instead the loser pulls everything into its capital: Crown-Clans 40 of 59 losers came home (12 still had a field army
on the fall turn, 7 were beaten in the field), and sat in the capital a median 9 turns before it fell (Crown-Candlewake 8.5,
Clans-Candlewake 7, three-way 4).

**Ahead but not closing.** From the turn the eventual winner held twice the fighters of every rival still standing and more provinces,
to the end: median 0-1 turns (q90 4.2 Crown-Clans, 10 Crown-Candlewake, 9.8 Clans-Candlewake, 11.2 three-way). Those turns were
spent at the gate without a siege or a march away more often than besieging the capital: Crown-Clans siege 43 / gate 24 / 2+ moves
away 17; Crown-Candlewake 56 / 76 / 51; Clans-Candlewake 45 / 76 / 68; three-way 28 / 77 / 112. Long games are mostly not a clear
winner failing to close; they are two even sides in stand-off (the stalemate) and a long road to the first siege (the marching).

**Unfinished games** (all at the cap of 60): Crown-Clans seed 2 Crown first (marching 18, besieging 11, stalemate 31); Clans-Candlewake
seeds 28 (Clans first), 25 and 27 (Candlewake first): together marching 21, besieging 22, stalemate 137.

### What a lever that leaves Crown-Clans unchanged could reach (turns above 16, summed over each group's 60 games)

| group | turns above 16 | of which in unfinished games | in decisive games won by | reachable under scope (b) |
|---|---|---|---|---|
| Crown-Clans | 371 | 44 | Crown 150, Clans 177 | none: fixed by construction |
| Crown-Candlewake | 630 | 0 | Candlewake 351, Crown 279 | all of it in principle; through the Candlewake's own data or AI, the 351 (56%) in the games it wins |
| Clans-Candlewake | 622 | 132 | Candlewake 341, Clans 149 | all in principle; through the Candlewake's own data or AI, the 341 (55%) in its wins |
| Three-way | 979 | 0 | Crown 395, Candlewake 340, Clans 244 | all of it, with a rule gated to games of three |

A Candlewake-only lever can shorten the games the Candlewake loses only by making it lose sooner, which moves C3 (already a miss in
Clans-Candlewake, Candlewake 63%). A general rule switched on "when the game seats the Candlewake" would reach everything but would be a
hidden, faction-conditional rule (the brief: nothing hidden that matters).

**Readout for the suggested land-share win** (not a rule; the games as played, read at turn starts): on Noonfork (18 provinces) some
faction held 9 or more at 3 turn ends running before the game ended in 60 of 60 three-way games, 15 turns early at the median (q25
8.5, q75 22). Ending them there gives lengths median 15 (q25 12.8, q75 20, q90 22, max 27), 34 of 60 at 16 or fewer and 3 under 10.
But the faction that met it was the eventual winner in only 30 of 60, so it would change who wins in half the games, and the computer
does not play for it yet.

### Data levers and what they touch

Gates: **cw0** = `cw0_legacy_digests` (every old combination, with and without sieges and independents); **main** = `main_records` and
**m5** = `m5_base_records` (M1, M2 and M4 computer games: no forts, sieges or Free Holds); **3w** = `three_way_records` (a fourth fixture:
any change to games of three must re-record it). Every change to Crown or Clans data also changes the two Candlewake pairs.

| lever | file, constant | phase it touches | changes Crown-Clans | gates it moves |
|---|---|---|---|---|
| Capital walls and repair | data/forts.gd `FortData.LEVELS` (citadel walls 9, repair 3; keep 6, 2), `START.capital` 3 | besieging | yes | cw0, 3w |
| Siege damage a turn | data/forts.gd `FortData.SIEGE` (camp 1, per_troops 10, troops_max 2, engine 1, engines_max 3, max 6) | besieging | yes | cw0, 3w |
| Storm odds (rules) | data/forts.gd `WALL_STEP` 3, `WALLS_DEFENSE_PER_STEP` 2, `COVER_DEFENSE` 2 | besieging, stalemate (lifted sieges) | yes | cw0, 3w |
| Storm/siege thresholds (computer) | ai/ai_sieges.gd `STORM_WIN` 0.75, `CAPITAL_STORM_WIN` 0.6, `RACE_STORM_WIN` 0.55, `SIEGE_START_WIN` 0.45, `SIEGE_STAY_WIN` 0.35, `ABANDON_ODDS` 0.35 | besieging, stalemate | yes | cw0, 3w (siege-only code; main/m5 untouched, inferred, not run) |
| Candlewake's press (computer) | ai/ai_wick.gd `PRESS_TURN` 8, `PRESS_RATIO` 1.25, `PRESS_LAND` 0.5, `PRESS_STORM_PCT` 45 | stalemate, besieging, in games the Candlewake leads | no | 3w only |
| Starting gold | data/factions.gd row `"gold"` 45 (each faction) | marching | Crown/Clans rows yes; Candlewake row no | Crown/Clans: cw0, main, m5, 3w; Candlewake: 3w |
| Gold a turn | data/map.gd (Twin Isle) province `income`; data/maps/noonfork.gd `income` | marching | Twin Isle yes; Noonfork no | Twin Isle: cw0, main, m5; Noonfork: 3w |
| Recruit costs | data/factions.gd unit `cost`; data/forts.gd `ENGINES` cost (Ram 18, Wallbreakers 16, Guttering Ram 18) | marching, besieging | Crown/Clans yes; Candlewake no | Crown/Clans units: all four; engines: cw0, 3w; Candlewake: 3w |
| Movement | rules (MoveOrder: one step; King's Roads two inside own land); map adjacency data/map.gd, data/maps/noonfork.gd | marching | rules and Twin Isle yes; Noonfork no | rules: all four; Noonfork: 3w |
| Free Holds garrisons | data/independents.gd `BASE_SIZE` 3, `MID_FROM` 7, `RICH_FROM` 9, `CAPTAIN_FROM` 8 | marching (contact) | yes | cw0, 3w |
| Fort recruit wait | data/forts.gd `CAPTURE_WAIT` 2 | stalemate | yes | cw0, 3w |
| Computer aggression | ai/ai_player.gd `SAFE_RATIO` 1.2, `MASS_SHARE` 0.6, `MASS_REACH` 3, `CAPITAL_WIN` 0.5, `WALK_IN_RATIO` 0.8, `AGGRESSIVE_SHARE` 0.5, `RISK_DISCOUNT_POINTS` 10; `SIEGE_STANDOFF_TURNS` 12 (with sieges), `STANDOFF_TURNS` 20 | marching, stalemate | yes | all four (`SIEGE_STANDOFF_TURNS`: cw0, 3w) |
| Three-seat targeting | ai/ai_player.gd `LEAD_MARGIN` 2 (three seats only) | three-way stalemate | no | 3w only |
| Land-share win (new rule) | gated like `EliminationRules.MIN_SEATS` (3) | three-way stalemate, endgame | no | 3w only |

### Read (for the owner and director; no lever tried)

1. **Three-way:** a land-share win for games of three is the one lever that reaches most of the 979 turns above 16 without touching
   two-seat games. The readout says it would bring the median from 31 to about 15, but its threshold (half the land, 3 turns) would
   hand the game to a faction that did not win as played in 30 of 60 games, so the share, the hold and the computer's play for it need
   their own measurement against the 25-42% win band.
2. **Candlewake pairs:** no lever is both reaching and low-risk. The Candlewake's press (ai/ai_wick.gd PRESS_*) reaches the turns of the
   games it wins (55-56% of the excess) and moves no byte gate, but it can raise the Candlewake's win share, and Clans-Candlewake already
   misses C3 (Candlewake 63%). The biggest single phase there is marching (Clans-Candlewake median 16 turns before the first rival siege),
   which the scope can reach only through the Candlewake's own economy or units.
3. Faster sieges (walls, damage, storm odds) are the levers the ticket named first, but a capital siege already lasts 2-3 turns; the
   turns go to marching before the first siege and to the stand-offs between sieges, and every siege lever changes Crown-Clans.

**Not verified:** phases are read at turn starts (a siege begun and ended in one turn comes from the siege log only); "came home" against
"destroyed" is a heuristic (fewer than half the field fighters turned up in the capital); "running" sieges are inferred to be broken off
(no end event); why marching takes 11-16 turns (Free Holds against the computer's massing) is not split; that siege-only AI constants
leave main/m5 untouched is inferred from those fixtures having no sieges, not run; the land-share readout ignores how the computer would
play under the rule. Tool: `tools/autoplay/length_diag.gd` (`--pair A,B`, `--three-way`, `--report`).
