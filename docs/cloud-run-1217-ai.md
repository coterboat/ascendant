# Cloud run 2026-12-17: the computer player and the shape of a game (lane AI-and-balance)

Branch `claude/ascendant-ai-1217`, from `main` b96837c. Newest work is at the bottom of each section; "For Alex" is kept current.
Linux container, 4 cores, Godot 4.5.1. A sister lane (`claude/ascendant-tickets-1217`) has the UI tickets; nothing here touches `ui/`.

## HANDOFF (05:10Z; this session stopped on the director's order, a successor owns the branch)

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

## For Alex

Nothing is decided or changed for you yet: no game change was kept tonight by this session. The two open cards (the capital
guard, Harvest) are built behind switches as patches 06 and 07 and still need both sides measured before the choice is put to you.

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

## Changes, one at a time

None kept. Seven written and unmeasured: the handoff table above and `docs/tickets-1217/`.

## Misses

None measured.
