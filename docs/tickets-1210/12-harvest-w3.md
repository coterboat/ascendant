# Harvest is 2-3% of the Candlewake's force (the design's band W3 is 10-20%)

**What a player sees:** Half-Death's Harvest raises a Combwarden or two from a won battle now and then; round 6's player called it "nice,
but small". The rest of the host comes from recruits (about 190 regulars a game in computer play).

**Evidence:** `tools/autoplay/pairs.gd -- --seed 1 --games 30` (both seat orders, every system on): Harvest is 2% of the host before
the run's computer fix and 3% after. One data try (lane cwhost, 12-10): Harvest values 1,1,2,2 -> 3,3,4,4 and the Free Hold 1 -> 2 took
it to 5% but broke C3 (the Crown won 17% of its games against the Candlewake, the Clans 29%); reverted.

**Why data can't reach it:** Harvest pays per won battle and the host is mostly bought. To reach 10% it would have to give several
times what it does, which wins games by itself first (the try above).

**Suggested fix (needs the owner; touches CANDLEWAKE.md's Harvest):** make Harvest a choice rather than a trickle. For example, after a
won battle in Deep Wake the Candlewake may take the dead as a new band instead of gold, or Harvest feeds the Risen (each harvested body
shortens the next Risen by a turn). Then measure W3 against C3 on the same seeds. Or restate W3 to what recruits-first play gives.

playtest: as the Candlewake, win three battles in Deep Wake; the report says what Harvest gave each time and the army card shows it.

## 12-11: three tries (lane b13-t12; nothing kept)

**Target (the director's, 12-11), all together:** W3, Harvest 10-20% of the Candlewake's force (`tools/autoplay/pairs.gd -- --seed 1
--games 30`, the four Candlewake cells, both seat orders, every system on); C3 held, each Candlewake pair 40-60% pooled over seat
orders, the Clans' pair no worse than today and the Crown's at 40% or above; W5, each Candlewake pair's median decisive game within 3
turns of the Crown-Clans control (20); three-way (`three_way.gd -- --games 60 --seed 1`) no faction or seat further outside 25-42%
than today, draws under 10%. Keep rule: nothing that takes a faction outside 25-42% three-way or a pair under 40%.

**Baseline, measured on 7856b60** (all six pair cells; the tries ran the four Candlewake cells, same seeds): W3 **2%** (2.3%: 3.97
Harvested a game against 174 regulars gained); the Crown-Clans control 53% Crown, median 20. Today the force is mostly bought, and
nearly half of it is one preset that has no Harvest at all:

| preset (seeds 1-30, both pairs, both orders) | games | recruits | Harvest | Risen | W3 in its games | CW won |
| --- | --- | --- | --- | --- | --- | --- |
| the Ninth Chandler's Vigil (Mother Tallow: no Harvest; Tallow Levy, Heavy Tithes) | 34 | 245.6 | 0 | 35.5 | 0% | 19/34 |
| the Long Procession (Half-Death, kept 10: Harvest 2) | 34 | 100.3 | 5.5 | 25.3 | 4.1% | 18/32 |
| the Harvest Moot (Half-Death, kept 4: Harvest 1) | 52 | 89.8 | 5.6 | 26.7 | 4.4% | 34/51 |

The Vigil's games hold 47% of the pooled force and give W3 nothing, so a pooled 10% asks the Half-Death games for about 20%: several
times today's Harvest, and the Half-Death presets already win 63% of their decisive games.

**The tries** (patch of each beside this file, `12-harvest-try1.patch` .. `-try3.patch`, each whole against 7856b60). Each is a data
change to Harvest plus a cut to the Candlewake's recruiting, so the dead replace bought troops instead of adding to them (the 12-10
lesson):
- **try 1:** Harvest 1,1,2,2 -> 5,5,6,6, the Free Hold 1 -> 3; the Candlewake computer's recruits take at most 65% of the turn's
  income (`AIWick.RECRUIT_SHARE`; all its spend when its capital is threatened), every preset.
- **try 2:** Harvest 8,8,9,9, the Free Hold 3; the cap at 30%, and only with a Harvest ruler (the Vigil spends as today).
- **try 3:** try 2's Harvest; the cap at 45%, Harvest ruler only, lifted while the host presses the win; Tallow Levy's Wickwardens
  5 -> 7 gold (shrinks the Vigil's bought host).

| pairs, seeds 1-30 | before | try 1 | try 2 | try 3 |
| --- | --- | --- | --- | --- |
| **W3** Harvest share of the force (10-20%) | **2%** (2.3) | **8%** (7.8) | **9%** (8.9) | 11% (10.6) |
| Harvest / recruits a game: Procession, Moot, Vigil | 5.5 / 100, 5.6 / 90, 0 / 246 | 17.8 / 116, 18.9 / 94, 0 / 153 | 25.5 / 93, 20.7 / 78, 0 / 246 | 22.7 / 104, 19.6 / 79, 0 / 111 |
| Crown vs CW, pooled (40-60%; seat orders) | 42% (43 / 40) | 49% (52 / 46) | **71%** (81 / 62) | 51% (48 / 53) |
| Clans vs CW, pooled (floor today 37%) | **37%** (41 / 32) | **32%** (29 / 36) | 48% (54 / 43) | 47% (50 / 45) |
| CW won by preset: Procession, Moot, Vigil | 18/32, 34/51, 19/34 | 21/29, 37/48, 6/31 | 6/31, 20/46, 19/34 | 18/31, 32/49, 8/34 |
| median decisive turns Crown-CW, Clans-CW (W5: at most 23) | 22, 20 | **28**, 23 | **25**, **26.5** | **24**, 20 |
| unfinished Crown-CW, Clans-CW (no draws in any) | 0, 3 | 5, 7 | 5, 4 | 3, 3 |
| problems (pairs.gd count) | 0 | 2 (seed 26, Clans cells) | 0 | 0 |

| three-way, seeds 1-60 | before | try 1 | try 2 | try 3 |
| --- | --- | --- | --- | --- |
| wins Crown / Clans / CW (25-42%) | 40.0 / **23.3** / 35.0 | 36.7 / 25.0 / 31.7 | 40.0 / **21.7** / 36.7 | **50.0** / 26.7 / **20.0** |
| wins by seat 1 / 2 / 3 | 30.0 / 35.0 / 33.3 | 28.3 / 36.7 / 28.3 | 36.7 / 31.7 / 30.0 | 31.7 / 35.0 / 30.0 |
| draws / unfinished / median length | 1 (1.7%) / 0 / 31 | 2 (3.3%) / 2 / 33 | 1 (1.7%) / 0 / 33 | 1 (1.7%) / 1 / 28 |
| first out Crown / Clans / CW | 14 / 26 / 20 | 17 / 20 / 21 | 13 / 24 / 23 | 12 / 21 / 26 |
| cheap capital falls: games (by loser Crown / Clans / CW) | 34 (14 / 7 / 20) | 37 (14 / 8 / 25) | 39 (10 / 13 / 25) | 39 (14 / 9 / 21) |

**What the three showed.**
1. **Try 1** (bold = a miss): the share cap starved the Vigil (bought 246 -> 153, won 19/34 -> 6/31) while the Half-Death presets,
   whose income grows as they win, bought as much as before plus 18 free Harvested: they won 58 of 77 and the Clans' pair fell to 32%.
   The capped computer banks its gold, and games got longer (Crown-CW 28).
2. **Try 2** reached 15-17% Harvest inside the Half-Death games, but the Vigil's untouched 285-a-game host held the pooled share at 9%,
   and the Half-Death presets at 30% spending lost (26 of 77; to the Crown 6 of 38): the Crown's pair went to 71%, the Clans fell to
   21.7% three-way, and banked gold lengthened both pairs (25, 26.5).
3. **Try 3** met W3 (11%) and C3 (Crown 51%, Clans 47%, both better than today) but missed W5 by one turn (Crown-CW 24 against 23)
   and moved the three-way far: the Crown 50.0%, the Candlewake 20.0% (a Candlewake whose Vigil buys at 7 and whose Half-Death banks
   more than half its income is out first in 26 of 60 games of three).
4. The pattern: W3 is pooled over presets, and the Vigil (no Harvest, the biggest bought host) is nearly half the denominator. Any
   number that brings the pooled share to 10% has to shrink the Vigil's host and swap most of the Half-Death host's recruits for
   Harvest. In two seats that can be balanced (try 3), but the same numbers sink the Candlewake in games of three, where the bought
   host is what holds the capital against two rivals, and the spending cap (gold left unspent) makes games longer.

**What would reach it (needs the owner):** data and AI constants alone didn't hold all four targets together in three tries. The
nearest (try 3) suggests two owner calls: (a) **W3 read over the Harvest presets only** (the Vigil's ruler has no Harvest, so W3 there
is 0 by rule; inside the Half-Death games try 2 and 3 already sit at 14-17%), which lets Harvest rise with no cut to the Vigil; or (b)
the ticket's rule change, Harvest as a choice that replaces recruiting (a won battle in Deep Wake gives the dead instead of gold), so
the trade is the player's and needs no unspent-gold cap. Both touch design/CANDLEWAKE.md §4.2/§9 and are not built here.
