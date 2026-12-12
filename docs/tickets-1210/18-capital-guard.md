# The capital guard and a Candlewake counterweight (ticket 18: guard measured, three counterweights missed, nothing kept)

**The owner's answer** (card ASC-WALKIN-1211, 12-12, in his words): "Build the capital guard plus a Candlewake counterweight as a new
ticket". The guard is ticket 14's try 1 (`_cover_capital` looks 3 moves out for every computer seat in games that seat the Candlewake;
Crown-Clans games keep 2; an army within the reach that would end the turn farther off stops one move closer than the reach). The
counterweight was to give the Candlewake another way to win in place of walk-ins, in Candlewake data or their computer's AI constants,
with no change to any rule Crown-Clans games use.

**Target (set before any run), all on the same seeds:**
- three-way (`tools/autoplay/three_way.gd -- --games 60 --seed 1`): each faction 25-42%, each seat 25-42%, draws under 10%;
- pairs (`tools/autoplay/pairs.gd -- --seed 1 --games 30`, all six cells): every pair 40% or more for each side, C3 40-60% pooled
  (judged pooled: the frozen Crown-Clans cell has the Clans at 36.7% in the Clans-first order on every build, so a per-order reading
  could never pass);
- games with a cheap capital fall below 34 of 60;
- reported beside them: median length (three-way and each pair), unfinished games, and the stalemate share of `length_diag.gd`'s phase
  split (a stand-off where nothing happens is a miss).

**Result: no try passed. No game change is kept;** the game files are d71d386's. The guard alone and each try are saved as whole
diffs against d71d386 beside this file: `18-guard.patch`, `18-try1.patch`, `18-try2.patch`, `18-try3.patch` (each try includes the
guard). The byte gates, `three_way_records` and every test are untouched.

## What was measured

Baseline is d71d386 (it reproduces ticket 14's 12-11 "before" column exactly). "Guard" is ticket 14's try 1 on d71d386 (it
reproduces 12-11's try 1 column exactly). The tries are each on top of the guard. Every column ran the same commands on seeds 1-60
(three-way, split into four runs of 15 with `--from/--to`) and 1-30 (pairs, one process per cell with `--only` and `--save`); stalemate
share from `tools/autoplay/length_diag.gd -- --three-way --seed 1 --games 60` (two halves), whose games matched three_way.gd's turn for
turn and winner for winner in every column.

### Games of three

| 60 games of three, seeds 1-60 | baseline (d71d386) | guard | try 1 | try 2 | try 3 |
|---|---|---|---|---|---|
| wins Crown / Clans / CW (band 25-42%) | 40.0 / 23.3 / 35.0 | 41.7 / 18.3 / 28.3 | 41.7 / 18.3 / 31.7 | 28.3 / 26.7 / 21.7 | 30.0 / 23.3 / 25.0 |
| wins by seat 1 / 2 / 3 (band 25-42%) | 30.0 / 35.0 / 33.3 | 41.7 / 30.0 / 16.7 | 40.0 / 35.0 / 16.7 | 28.3 / 21.7 / 26.7 | 31.7 / 18.3 / 28.3 |
| draws / unfinished (of 60) | 1 / 0 | 0 / 7 | 0 / 5 | 0 / 14 | 0 / 13 |
| median length (finished games) | 31.0 | 36 | 35 | 39.0 | 38 |
| first out Crown / Clans / CW | 14 / 26 / 20 | 13 / 23 / 17 | 12 / 25 / 18 | 13 / 14 / 19 | 15 / 14 / 18 |
| median turn out Crown / Clans / CW | 24.0 / 24.5 / 23 | 29.0 / 29.0 / 29.0 | 31.0 / 28.5 / 28.5 | 33 / 38.0 / 36 | 31 / 38 / 37.0 |
| games with a cheap capital fall (by loser Crown / Clans / CW) | 34 (14 / 7 / 20) | 16 (6 / 2 / 10) | 18 (6 / 4 / 11) | 17 (7 / 5 / 6) | 13 (6 / 4 / 3) |
| capitals taken by Crown / Clans / CW (cheaply) | 52 (18) / 19 (7) / 47 (16) | 56 (8) / 18 (7) / 34 (3) | 57 (10) / 18 (7) / 35 (4) | 38 (6) / 31 (9) / 30 (3) | 38 (4) / 30 (5) / 35 (4) |
| seat-3 wins Crown / Clans / CW (of 20 each) | 6 / 7 / 7 | 3 / 5 / 2 | 3 / 4 / 3 | 7 / 5 / 4 | 7 / 5 / 5 |

(median turn out: the middle of the turns each faction went out, in the games it went out.)

### Two players (both seat orders; "Crown first" is the Crown in seat 1)

| pairs.gd seeds 1-30 (share of decisive games) | baseline (d71d386) | guard | try 1 | try 2 | try 3 |
|---|---|---|---|---|---|
| Crown-CW, Crown first | Crown 43.3% (13 of 30), median 24.5; unf 0 | Crown 40.0% (12 of 30), median 24.5; unf 0 | Crown 40.0% (12 of 30), median 24.5; unf 0 | Crown 44.8% (13 of 29), median 24; unf 1 | Crown 44.8% (13 of 29), median 24; unf 1 |
| Crown-CW, CW first | Crown 40.0% (12 of 30), median 21.5; unf 0 | Crown 35.7% (10 of 28), median 23.5; unf 2 | Crown 35.7% (10 of 28), median 23.5; unf 2 | Crown 35.7% (10 of 28), median 23.5; unf 2 | Crown 35.7% (10 of 28), median 23.5; unf 2 |
| Crown-CW, pooled | Crown 41.7% (25 of 60), median 22.0; unf 0 | Crown 37.9% (22 of 58), median 24.0; unf 2 | Crown 37.9% (22 of 58), median 24.0; unf 2 | Crown 40.4% (23 of 57), median 24; unf 3 | Crown 40.4% (23 of 57), median 24; unf 3 |
| Clans-CW, Clans first | Clans 41.4% (12 of 29), median 20; unf 1 | Clans 37.9% (11 of 29), median 20; unf 1 | Clans 37.9% (11 of 29), median 20; unf 1 | Clans 37.9% (11 of 29), median 20; unf 1 | Clans 37.9% (11 of 29), median 20; unf 1 |
| Clans-CW, CW first | Clans 32.1% (9 of 28), median 20.0; unf 2 | Clans 41.4% (12 of 29), median 23; unf 1 | Clans 41.4% (12 of 29), median 23; unf 1 | Clans 37.9% (11 of 29), median 23; unf 1 | Clans 37.9% (11 of 29), median 23; unf 1 |
| Clans-CW, pooled | Clans 36.8% (21 of 57), median 20; unf 3 | Clans 39.7% (23 of 58), median 21.0; unf 2 | Clans 39.7% (23 of 58), median 21.0; unf 2 | Clans 37.9% (22 of 58), median 22.0; unf 2 | Clans 37.9% (22 of 58), median 22.0; unf 2 |
| Crown-Clans, Crown first | Crown 41.4% (12 of 29), median 20; unf 1 | Crown 41.4% (12 of 29), median 20; unf 1 | Crown 41.4% (12 of 29), median 20; unf 1 | Crown 41.4% (12 of 29), median 20; unf 1 | Crown 41.4% (12 of 29), median 20; unf 1 |
| Crown-Clans, Clans first | Crown 63.3% (19 of 30), median 19.5; unf 0 | Crown 63.3% (19 of 30), median 19.5; unf 0 | Crown 63.3% (19 of 30), median 19.5; unf 0 | Crown 63.3% (19 of 30), median 19.5; unf 0 | Crown 63.3% (19 of 30), median 19.5; unf 0 |
| Crown-Clans, pooled | Crown 52.5% (31 of 59), median 20; unf 1 | Crown 52.5% (31 of 59), median 20; unf 1 | Crown 52.5% (31 of 59), median 20; unf 1 | Crown 52.5% (31 of 59), median 20; unf 1 | Crown 52.5% (31 of 59), median 20; unf 1 |

### Stalemate share (length_diag.gd phase split)

| length_diag, 60 games of three: share of all turns | baseline (d71d386) | guard | try 1 | try 2 | try 3 |
|---|---|---|---|---|---|
| marching | 43.5% | 41.8% | 41.9% | 44.3% | 45.2% |
| besieging | 22.3% | 19.9% | 19.7% | 16.6% | 15.7% |
| last_capital | 1.3% | 0.7% | 0.8% | 1.7% | 1.2% |
| stalemate | 32.9% | 37.5% | 37.5% | 37.4% | 37.9% |
| stalemate share in unfinished games | - | 52.4% | 52.3% | 49.0% | 45.3% |
| games read | 60 | 60 | 60 | 60 | 60 |

Crown-Clans cells: the guard's two Crown-Clans cells were re-run and are byte for byte the baseline's (`--save` files identical). Every
try's change sits behind the Candlewake computer (`AIWick.on`) or the guard's gate, so those two cells were not re-run for the tries;
their column repeats the guard's.

## What the Candlewake lose when the walk-ins close (guard against baseline)

- **Capitals the Candlewake take:** 47 (16 cheaply) before, 34 (3 cheaply) with the guard. By force: 31 and 31. The guard removes
  exactly their walk-ins; their sieges and storms take no more and no fewer.
- **Their capital sieges mostly fizzle.** With the guard (first 30 games, length_diag): the Candlewake began 12 sieges of Crownkeep;
  2 took it, 8 were walked away from (4 of those after the walls were at 0 or 1). Seed 8 (scratch replay of the Candlewake's notes,
  turns 20-24): the host marched on Crownkeep at flame 0 (a siege camp is no harbour), "Besieging Crownkeep ... in the open it is
  close (62%)", then 48%, and on the breach turn "Leaving the siege of Crownkeep for Larkhill: in the open it is close (40%)": guttering
  wore the host down below the 45% the breach turn needs.
- **Who gains:** the Crown takes the Long Vigil about as often (31 to 29) but by force now (14 to 23), and the Clans' capital more
  (21 to 27). The Crown rises to 41.7%, the Clans fall to 18.3%; 7 games stall to the turn cap (stalemate 32.9% to 37.5% of all turns;
  52% inside the unfinished games).
- **Seat 3 falls to 16.7%** (10 wins: Crown 3, Clans 5, Candlewake 2, against 6 / 7 / 7 before). Every faction wins less from seat 3;
  the cause was not found (as on 12-11).

## The three counterweights (each on top of the guard; patches beside this file)

1. **Try 1: the Candlewake don't wait at a rival's capital** (`AIWick.SIEGE_CAPITALS_HARD`; "a better storm, a faster siege"). At any
   rival capital the Candlewake computer judges its siege at the odds it uses when pressing the win, whether or not it presses: starts
   at the stand-off's 40%, storms at 45% (`PRESS_STORM_WIN`), and stays through the breach at the stay odds (35%), not the start odds.
   Why: the seed-8 picture above; their capital sieges die of guttering on the breach turn. Its note: "a siege camp is no harbour, so
   at a rival's capital we don't wait for better odds while the flame burns down".
2. **Try 2: try 1, plus the host marches on the leader, plus a dearer press in two-seat games.** (a) In a game of three, while both
   rivals stand, the Candlewake host's objective is the rival with the most land (ties: more fighters seen), however far
   (`AIWick.MARCH_ON_LEADER`, `AIWick.leader`). Why: with the guard the Crown wins by taking the Clans' capital by force (27 times);
   a Candlewake that goes for the leader instead of the weaker seat should lift the Clans and take the Crown down. (b) In a two-seat game
   the press needs 1.5 times the strength it sees (`PRESS_RATIO_TWO`; 1.25 stays in games of three). Why: with the guard both pairs sit
   just under the floor (the Crown 41.7% to 37.9%; the Clans 36.8% to 39.7%), and lane cwhost's press is what moved those pairs toward
   the Candlewake (Crown 43% to 40%, Clans 50% to 45%, docs/cloud-run-1209.md).
3. **Try 3: try 2, plus the press in a game of three against the leader** (`PRESS_THREE`, from turn 20 (`PRESS_TURN_THREE`), holding a
   third of the land (`PRESS_LAND_THREE` 0.34), at 1.25 times the strength it sees of the leader's armies). Why: try 2's stalls. A
   scratch replay of try 2's seed 13 (all three alive at turn 60) shows the Candlewake with about 300 fighters in 40 armies sitting at
   the Long Vigil on turn 44 ("Massing at Paleford before pushing on to Chimehill: the road ahead is guarded by stronger armies"). The
   press (march whatever the flame, storm at 45%) was the Candlewake's tool for breaking that; cwhost kept it out of games of three
   because pressing one rival handed the war to the other, which the guard now answers by covering the Long Vigil.

## What the tries showed

- **The guard works as on 12-11:** games with a cheap capital fall 34 to 16, and it lands the same misses (the Clans 18.3%, seat 3
  16.7%, 7 games at the turn cap, stalemate 32.9% to 37.5% of all turns), plus the Crown under the floor in Crown-Candlewake pairs
  (37.9%) and the Clans still under it in Clans-Candlewake pairs (39.7%).
- **Try 1 barely moves anything.** The Candlewake take one more capital (35) and win two more games (31.7%); 5 games stall instead of 7;
  in pairs it changed one game of 180 (Clans first, seed 23: the same winner, 43 turns, not 56). Fighting through the breach at 35-45%
  odds is not the Candlewake's missing way to win: they rarely reach a rival's breach with a host that can still win there.
- **Try 2 balances the factions and stalls the board.** Marching on the leader takes the Crown down to 28.3% and lifts the Clans to
  26.7% (their capital is taken 32 times, not 43; first out 14 times, not 23), but the Candlewake fall to 21.7% and 14 games of 60 stall
  to the turn cap (median length 39). The dearer press in two-seat games moves the Crown-Candlewake pair by one game (37.9% to 40.4%)
  and costs the Clans one (39.7% to 37.9%): no pair passes.
- **Try 3's press does not break the stalls.** 13 games still reach the turn cap; the Candlewake recover to 25.0% but the Clans fall to
  23.3% and seat 2 to 18.3%; cheap falls 13. Its pairs are try 2's byte for byte (the press against the leader only plays with both
  rivals standing).
- **Across all four builds with the guard,** none has every faction and every seat in band (draws hold in all), and the turn-cap games (5-14 of 60) take
  wins from every faction and seat: the guard turns about a tenth to a quarter of the games of three into stand-offs that a Candlewake
  AI constant did not undo. Closing the walk-in still needs a counterweight that is not an AI distance or an AI odds threshold, or the
  guard itself weakened (ticket 14's try 2: an even chance at three moves). That is a question for the owner, not a fourth guess here.

## Not verified

- The Crown-Clans pair cells were not re-run for tries 1-3 (they were for the guard, byte for byte the baseline's); every try's change
  is behind the Candlewake computer or the guard's gate.
- Why seat 3 falls under the guard (16.7% with the guard and try 1; 26.7% and 28.3% in tries 2 and 3, where seat 2 falls instead).
- The scratch replays (seed 8 on the guard, seed 13 on try 2) are single games; the notes quoted are those games'.
- No newcomer or human game was played on any of these builds.

**Tests on the branch's commit** (game files are d71d386's): `tools/compile_check.gd` 636 scripts checked, 0 failed; `tests/runner.gd
--only=` test_cw0_byte_gate, test_paths_off, test_sieges_off, test_fog_off, test_magic_off, test_m5_fields, test_three_way_records,
test_ai_capital_cover, test_ai_cw_host, test_ai_candlewake, test_ai_sieges, test_cw_pair_bands, test_faction_audit,
test_relief_joins_garrison: 102 passed, 0 failed, no SCRIPT ERROR. Every try tree also passed `tools/compile_check.gd` (636, 0 failed)
before its runs. Known noise in the runs: the forecast.research and simulator log_wick_recruits Nil SCRIPT ERROR lines only.

playtest: none (no game change). To see the guard, apply `18-guard.patch` and, as the Crown on Noonfork, stand a small army three
moves from the Long Vigil while the Candlewake host is away.
