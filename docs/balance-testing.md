# Balance testing: one tool, three tiers

`tools/balance/check.py`. Every lane uses it, so every lane's numbers mean the same thing.

## What it costs

Measured on the 4-core cloud box, Godot 4.5.1, all four cores busy (a game alone on an idle core is about a third faster).

| | a game | a game turn |
|---|---|---|
| game of three on Noonfork (18 provinces) | 19 s (median game 25 turns) | 0.7 s |
| game of three on Highnoon (28 provinces) | 44 s (median game 31 turns) | 1.3 s |
| duel on the Twin Isle | about 15 s (most 5-10 s; a long Candlewake game 80 s) | |

| tier | what it plays | process-minutes | minutes on the clock, 4 cores |
|---|---|---|---|
| **SMOKE** | 12 games of three, the first map | 3.7 (measured) | **1.5** (measured) |
| **CHECK** | 30 games of three on every map of the set | 9.4 a Noonfork, 21.8 a Highnoon (both measured); about 50 for three maps | 4 a Noonfork, 6.5 a Highnoon; **about 15** for three maps |
| **FULL** | 120 games of three on every map, 60 duels a pair | about 250 for three maps and the duels (not yet run) | **a little over an hour** |

A game already played is not played again (see "The cache"): a second SMOKE on the same code takes 0.05 s.
So compute is cheap. What costs is a lane waiting on a serial run, and a table nobody can compare with another lane's.

## When to run which

| you have | run | not |
|---|---|---|
| an ordinary change (a screen, a text, a refactor, a rule that is off by default) | **SMOKE** | CHECK |
| a balance-affecting change **ready to report** | **CHECK**, once | CHECK per tweak; FULL |
| a batch of merged changes on the integration branch | **FULL**, a few times a night at most | FULL on a lane's branch |
| a question about games that were already played | arithmetic on the cached rows (below) | any run |

While tuning a number, use SMOKE to see that nothing breaks and your own lane's trace for the thing you are tuning. CHECK is for the
number you are about to tell somebody.

## How to run it

```
python3 tools/balance/check.py smoke
python3 tools/balance/check.py check
python3 tools/balance/check.py check --rules "ASCENDANT_DEFENSE=1 ASCENDANT_BUILDS=tithes" --label "levies, the Clans tithed"
python3 tools/balance/check.py full                      # the integration branch only
python3 tools/balance/check.py report LABEL rows.jsonl   # the one line, from rows you already have
python3 tools/balance/check.py cost                      # seconds a game per map, from the cache
```

- **Rules are switched by the bench's environment names** (`--rules`), the same ones `bench.sh` takes. A rule your lane adds needs
  one such switch read in `tools/autoplay/simulator.gd`, or the check cannot play it.
- **The pace is Standard unless `--rules` says otherwise** (`ASCENDANT_PACE=quick` replays the game from before paces).
- **`--games N`** plays N games a map instead of the tier's number, for one row on one map (`check --maps wilds3l --games 60`).
- **Generated lands:** `--maps wilds3`, `wilds3m` or `wilds3l` (small, medium, large) plays another land each game: land seed 1000 + the
  game's. They are not in the set.
- **It uses every core** (`--jobs N` to change). Seeds are split over the processes and the rows merged in seed order, so the
  result is the same as one process playing them in a row (checked: seeds 1-4 serial equal the parallel rows, turn for turn).
- **Commit before you run.** With uncommitted changes under `rules/`, `ai/`, `data/` or `tools/autoplay/` the run still plays, but
  nothing is cached and the header says so.
- Exit code 0 when there are no problems (SMOKE: and the games finish). Bands are reported, never gated.

## The one report line

```
noonfork                30 games | Crown 33%, Clans 27%, Candlewake 37% | median 24.5 turns, decided 16, 1 at the cap | rival battles 5 a game | quiet last-third turns 58% | problems 0
```

- **Shares** against the band (25-40% in games of three; 40-60% for the first-named faction in duels). A share outside it is marked
  **(out, could be luck)** when the games played cannot tell it from the band's edge, and **(OUT)** when they can.
- **decided:** the first turn from which the winner was never behind on land again. **rival battles:** battles between seated
  factions, a game (fights with neutrals are not counted). **quiet last-third turns:** turns in the last third with no battle
  anywhere. **problems:** rule violations and errors; anything but 0 is a bug to report with its seed.
- With more than one map, a line a map and a **pooled** line. Quote the pooled line; look at the maps for a map-shaped problem.

## What each tier can and cannot see

A faction's share of n games wobbles by luck alone. These are the 95% ranges around a true third:

| games | one share is known to within | two rows differ for real only beyond | what that means |
|---|---|---|---|
| 12 (SMOKE) | ±27 points | 38 | nothing about balance. That is why SMOKE judges none |
| 30 (CHECK, one map) | ±17 | 24 | a faction at 10% or 60% |
| 90 (CHECK, three maps pooled) | ±10 | 14 | a faction at 20% or 45%; a rule that moves somebody 15 points |
| 120 (one map of FULL) | ±8 | 12 | what every table of 12-22 was; a 5-point move is not visible |
| 360 (FULL, three maps pooled) | ±5 | 7 | a faction at 27% against a band edge of 25% is still not settled |

Playing the same seeds with and without a rule helps less than it looks: a rule changes the games from about turn 5, and 70-90 of
120 seeds keep their winner. Seen on 12-22: the Clans at 20.0% and 24.2% of 120 under two versions of one rule, and the two halves
of one run giving them 17 and 14 wins of 60.

**Breadth before depth.** 30 games on each of three maps tells more than 90 on one: on 12-22 the Crown won 37% of 120 on Noonfork
and 53% of 60 on Highnoon under the same rules. No number of Noonfork games would have shown that.

## Stopping early

In CHECK and FULL each row plays its first third, and stops there if a faction is already **(OUT)**: at 10 of 30 that takes 8 wins or more (no
low count is clear that early); at 40 of 120, 4 wins or fewer, or 23 or more. The line says "STOPPED EARLY". `--no-stop` plays it out. A stopped row is an answer ("clearly broken"), not a
measurement; do not quote its percentages.

## The cache: never replay a baseline

Every finished game is kept in `balance-cache/<code>/<rules>/<map>.jsonl.gz`, in the repository (about 1.6 KB a game).

- `<code>` is a hash of the committed contents of `rules/`, `ai/`, `data/` and `tools/autoplay/`: a commit that touches only
  screens, docs or tests keeps the key, so its games are still there.
- `<rules>` is the `--rules` switches (with the pace), `<map>` the map or the duel pair, and a game is found by its seed.
- So "the game without my rule" is looked up, not played: run the check without your switch once on a commit, and every lane on
  that code gets the row in under a second. A bigger tier reuses the smaller one's games (CHECK plays 18 more after a SMOKE).
- **Commit the cache with your change.** A baseline another lane already played arrives when you merge it.

## The ledger: every row, for later

Every run of the check also appends a line a row to `balance-ledger/ledger.jsonl` (when, code, branch, map, seeds, every switch,
the game's own flags, and the results), by itself. Commit it with your change. `python3 tools/balance/ledger_report.py --by map`
reads it back: win rates by faction over time or by any condition, each with its games and its 95% range. The line's shape is in
`balance-ledger/README.md`. A lane's own recorder adds its rows with `tools/balance/ledger.py add`.

## Arithmetic first

Each cached game is one JSON line: who won and how, and for every turn and seat its land, income, gold, army (at recruit prices
and in bodies), research a turn, nodes done, and its battles with rivals and with neutrals that turn. Most questions that sound
like "run it again and count" are a few lines of Python over those rows: when the leader pulled away, what a faction's army was on
turn 12, how many turns the last third had no battle. `tools/autoplay/pace_report.py` and `check.py report` are two such readers.
If your question needs a count that is not in the row, add it to `tools/autoplay/pace_trace.gd`'s `_on_turn` (it changes the code
key once) rather than writing a second recorder.

## The map set

`MAPS` at the top of `check.py`, in order: **Noonfork**, then the neutrals lane's **Highnoon** (28 provinces), **Longmarch** (21,
a ring of gate towns) and **Broadmead** (28 poor provinces, plains-heavy); each is skipped, and named, in a tree that does not
have it. All four are wheels: three alike thirds. A lane that adds a fixed map for three adds its id there; CHECK and FULL then play it. Duels are on the Twin Isle,
which seats two.

- **Turn order is rotated:** game g seats the factions in the g-th of the six orders, so every faction plays every seat equally.
- **Corners are not rotated, and cannot be today:** a faction always starts on its own capital (`FactionData.capitals_for`). On a
  map made as a wheel that is no bias, and it can be shown rather than assumed: Highnoon's three corners have the same roads,
  the same gold and the same terrain within one, two and three moves of the capital (1 / 6 / 10 provinces; within two moves, 2
  forest, 3 hills, 1 plains, 41 gold), and `tools/balance/land_fairness.gd` (neutrals lane) gives the same neutral strength.
  A map that is not a wheel needs the capitals swapped in the map's data as a second map id, or it judges corners, not factions.
- **Random maps** are not in the set yet. When the neutrals lane has lands for three made from a seed, they join as one more
  entry of `MAPS` whose map differs by seed; until then a random land is a lane's own trace, not a CHECK row.

## What it does not do

- It does not decide. The band is a mark on a line; Alex accepts or rejects.
- It does not measure people. Every seat is the computer at Normal; "a stomp" is not in these numbers.
- It plays the default pace and the land win, and no rule that is off in the bench by default, whatever a new game ticks.
