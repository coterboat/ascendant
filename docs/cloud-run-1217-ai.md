# Cloud run 2026-12-17, lane AI and balance (the computer player and the shape of a whole game)

## HANDOFF (read this first)

**State:** branch `claude/ascendant-ai-1217`, started from `main` (b96837c) at ~05:00Z by the second session of this lane: the first
session's branch never reached GitHub (fetch retried 04:30-05:00Z), so nothing of its work is here; its baselines were re-run.
Newest entry first below. Each change is its own commit so any can be dropped.

**Next steps, ranked:** (1) the story review's finding 3 (a third faction counted as the defender's ally when judging a siege);
(2) finding 1 (the capital garrison holds every home army against a rival 2-3 moves off); (3) finding 2 (sieges left on the breach
turn); (4) tickets 13/04 (capital cover in two-seat games and games without sieges); (5) tickets 14/18 guard behind a switch, both
sides measured, choice to Alex; (6) tickets 12 and 11.

**Tools:** Godot 4.5.1 at `/opt/godot/Godot_v4.5.1-stable_linux.x86_64`; `tools/autoplay/three_way.gd` (60 games of three,
seeds 1-60, four processes of 15 with `--from/--to`), `tools/autoplay/pairs.gd` (seeds 1-30, `--only` per cell, `--save`, `--merge`),
`tools/autoplay/length_diag.gd`, and the new `tools/autoplay/game_story.gd` (one game as a readable story).

## Harness and baseline

The harness the last run built is kept as it is (three_way.gd, pairs.gd, length_diag.gd, fall_diag.gd). New this run:
`tools/autoplay/game_story.gd` prints one computer game turn by turn (each seat's gold, land, armies with sizes and destinations,
other orders, the computer's notes, and the turn's events in the report's words) through the simulator's `on_plan` and a new
read-only `on_turn` hook. Its seed-1 game of three matched three_way.gd's row (Crown, seat 1, 24 turns).

**Baseline, main b96837c, 60 games of three (seeds 1-60):** identical to the 12-11/12-12 baseline (d71d386) in every number:

| 60 games of three | baseline b96837c |
|---|---|
| wins Crown / Clans / CW (band 25-42%) | 40.0 / **23.3** / 35.0 |
| wins by seat 1 / 2 / 3 | 30.0 / 35.0 / 33.3 |
| draws / unfinished / median length | 1 / 0 / 31 |
| first out Crown / Clans / CW | 14 / 26 / 20 |
| games with a cheap capital fall (by loser Crown / Clans / CW) | 34 (14 / 7 / 20) |

Since it reproduces d71d386 exactly, the pairs baseline is taken as ticket 18's d71d386 column (docs/tickets-1210/18-capital-guard.md).

## The story review (20 computer games read by eye)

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

## For Alex

- (nothing yet)

## Not verified

- The first session's work (never pushed) is lost; its baselines were re-run, its AI reading was redone by the story review.
