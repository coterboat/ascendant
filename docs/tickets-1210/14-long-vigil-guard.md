# The Candlewake lose their capital cheaply in games of three (21 of 60 games)

**What a player sees:** in a game of three on Noonfork, the Candlewake computer's host marches three or more moves from the Long Vigil
(a siege, Free Holds fights to feed its flame, harbour-to-harbour marches) and a smaller rival army walks into the capital behind it.
Newcomer rounds 8 and 9 both found it within 16 turns (round 10, the Crown, never went that way). **Round 12 (12-10, on 7eaf0df,
with the capital cover merged) confirms it as a human finding:** a fresh Crown player, told nothing about the Candlewake, won on turn 23
by storming the Long Vigil (garrison about 16, walls 9 of 9; "Storm: likely win 24/24 · none fall") while the Candlewake host of 41-43
and their ruler sat next to Crownkeep: "Their capital stayed weakly held (~16), so I won by going round their army."
(docs/newcomer/round12.md, shot round12-shots/131441_lv23b.jpg.)

**Evidence:** `tools/autoplay/three_way.gd`, 60 computer games, seeds 1-60, on 0370166 / 696ae81 (merged): a capital fell to an army
smaller than its seat had elsewhere in 33 of 60 games; by loser Crown 12, Clans 7, **Candlewake 21**. `_size_garrison` keeps home armies
only against rival armies 2-3 moves away, and `_cover_capital` only recalls armies within 2 moves; a rival host 4 moves out is invisible
to both and arrives before the host can turn.

**Tried (12-10, lane cwhost, not kept):** the home garrison looks out to 4 moves for the Candlewake, in games of three only
(`AIWick.GUARD_REACH`; patch beside this file, `14-long-vigil-guard.patch`).

| 60 games of three | before | v7: any rival 4 out | v8: only while the host is away |
| --- | --- | --- | --- |
| wins Crown / Clans / Candlewake (band 25-42%) | 40.0 / 26.7 / 31.7 | 30.0 / **23.3** / 40.0 | 36.7 / **23.3** / 36.7 |
| wins by seat 1 / 2 / 3 | 25.0 / 36.7 / 36.7 | 38.3 / 30.0 / 25.0 | 35.0 / 30.0 / 31.7 |
| first out Crown / Clans / Candlewake | 14 / 23 / 22 | 12 / 24 / 21 | 14 / 24 / 21 |
| games with a cheap capital fall | 33 | 24 | 30 |
| cheap falls by loser: Crown / Clans / Candlewake | 12 / 7 / 21 | 13 / 5 / **12** | 11 / 8 / **15** |
| unfinished / draws / median length | 1 / 0 / 29 | 3 / 1 / 30 | 1 / 1 / 30 |

The guard works (21 to 12 or 15) but a Candlewake that survives more often wins more (31.7% to 40% or 36.7%), mostly at the Clans'
expense: the Clans fall to 14 wins of 60 (23.3%) against a floor of 15.

**Suggested fix (my pick first):** (1) the guard for every computer seat at once, so a capital the host has left is held against
the largest seen rival that could reach it within the host's return time; the Clans' capital fell the same way in round 10, and guarding
only the Candlewake moved the wins to them; (2) if that still moves the band, the guard with a smaller garrison factor at that range.
In general: the rule ("keep a home garrison sized to the largest seen rival army that can reach the capital within the host's
return time, or don't march the host beyond it") together with a counterweight in the same change: the same guard for every computer
seat (so the Clans' capital is covered too: round 10 walked into theirs), or a smaller garrison factor at that range. Re-measure on
seeds 1-60; keep only if every faction and seat stays in band. Two-player games are untouched (games of three only); see ticket 13.

playtest: as the Crown on Noonfork, wait for the Candlewake host to march away and walk a small army into the Long Vigil.

## 12-11: diagnosis and three tries (lane b12-t14; nothing kept)

**Target (the director's, 12-11), all together on seeds 1-60:** cheap capital falls down from 34 of 60 games (by loser Crown 14,
Clans 7, Candlewake 20); each faction 25-42% of three-way wins (today 40.0 / **23.3** / 35.0); each seat 25-42% (30.0 / 35.0 / 33.3);
draws under 10%; the pair floors (C3, 40-60%, pairs.gd seeds 1-30): Crown-CW the Crown 42%, Clans-CW the Clans **37%**.

**Ten cheap falls** (on 423e5a3; `tools/autoplay/fall_diag.gd -- --case SEED:LOSER:TURN` prints who was where, the loser's orders and
notes and the Danger forecast for the two turns before the fall). d = moves from the loser's capital.

| seed, turn | loser, by | the taker | garrison | the loser's host | its notes and forecast |
| --- | --- | --- | --- | --- | --- |
| 3, t14 | Crown, by CW | ~25 at d1 for three turns | 19 + 8 recruits | 21 at d4, pulled back to d3, not home | "Holding Crownkeep ... close, 38%"; Danger: likely win at ~25, likely loss at 28. Survivors 11 < 26: partly a fair storm |
| 15, t20 | Crown, by Clans | 21 at d3, d2, d1 | none (recruits went to the captured Long Vigil) | ~40 at d5-6 storming Ashgate | t19: "Guarding Crownkeep ... no army of ours is near enough to come back (3%)" |
| 21, t15 | Crown, by CW | 1 fighter, d3 > d2 > d1 > in | 2, left on t13 (recruits "would hold" a 1-fighter army 3 out) | 52 at d3 massing on the Long Vigil | t14 the cover counted recruits who were bought at Highgate; t15 "Crownkeep is open"; Danger: "1-2 fighters could walk in" |
| 10, t37 | Clans, by Crown | 12 at d2 > d1 | 13 + 7 | 40 at d3, marched to d4 to take Midfold | "Holding Fangridge ... likely win, 83%"; the Crown's storm forecast 92% |
| 46, t16 | Clans, by CW | ~70 at d1 | 3 | 42 came home in time and lost | Danger 0 of 6. Not a walk-in: the measure counts the taker's survivors (20 < 42) |
| 52, t11 | Clans, by CW | 25 at d3 > d2 > d1 | 1, then 5 + 3 | 21 at d2 marched d3 > d4 > d5 to besiege Crownkeep | t9 "Keeping the garrison: an enemy army at Ashgate is three moves away"; t10 "Guarding Fangridge ... no army near enough (17%)"; Danger 0 of 6 |
| 2, t19 | CW, by Crown | 37 at d3 > d2 > d1 | 1, then 15 | 52 at d4 > d3 (t17), then d3 > d4 (t18) with the Crown at d2; storms Ravenhold d5 on t19 | "Keeping the garrison ... two moves away"; t19 "Gathering ... likely loss, 5%"; Danger 0 of 6 |
| 18, t15 | CW, by Crown | 12 at d2 > d1 | 18 sallied with Mother Tallow (t14, "likely win 100%") and did not come back; 8 left | 20 came to d1 (t13), then back out to d2 and d3 | "Gathering ... likely loss, 0%"; Danger 1 of 6 |
| 27, t11 | CW, by Clans | 19 at d3 > d2 > storm | 1 + Mother Tallow + 6 recruits | 24 at d3 massing on Crownkeep, marched to d4 on t10 | t10 "Guarding the Long Vigil ... no army of ours is near enough to come back (8%)"; the Clans' storm 100% |
| 34, t12 | CW, by Crown | 10-17 at the walls | 10 | 15 at d2, pulled back to d3 from a Clans army of 24 | Danger 0 of 6: squeezed between both rivals |

**The cause.** In seven of the ten (3, 15, 21, 10, 52, 2, 27) the seat's host was three or more moves from its capital and, on the
turns before the fall, marched farther away (massing, a capture, a siege) while a rival army it could see stood two or three moves
from the capital. The capital cover reacts only to a rival exactly two moves out and calls back only armies within two moves; the
garrison rule keeps only armies already at home; the last-turn defence recalls only neighbours. A host three moves out is never told
to turn, so by the time the rival is next door it is two turns from home, and the notes say so ("no army of ours is near enough to
come back"). The other three are not walk-ins (46: a bigger host won, which the survivor count calls cheap; 34 and 18: squeezed or
sallied out).

**Tries** (AI constants only; `_cover_capital` looks out `COVER_REACH` moves in a game with the Candlewake, Crown-Clans games keep
two; an army up to that far that would end the turn farther off stops at reach - 1; patch of try 3 beside this file,
`14-cover-reach-1211.patch`; tries 1 and 2 are the same patch with the later constants left out):

| | before | try 1: reach 3, every seat | try 2: + at 3 moves only an even chance (0.5, not 0.65) | try 3: + the Candlewake's own reach 4 |
| --- | --- | --- | --- | --- |
| wins Crown / Clans / CW (25-42%) | 40.0 / **23.3** / 35.0 | 41.7 / **18.3** / 28.3 | **45.0** / 28.3 / **23.3** | **45.0** / 26.7 / **18.3** |
| wins by seat 1 / 2 / 3 | 30.0 / 35.0 / 33.3 | 41.7 / 30.0 / **16.7** | 38.3 / 41.7 / **16.7** | 31.7 / 28.3 / 30.0 |
| first out Crown / Clans / CW | 14 / 26 / 20 | 13 / 23 / 17 | 15 / 21 / 22 | 14 / 18 / 22 |
| the CW's share of first eliminations | 33% | 32% | 38% | 41% |
| median turn out Crown / Clans / CW | 24 / 25 / 23 | 29 / 29 / 29 | 29 / 27 / 30 | 34 / 27 / 32 |
| unfinished / draws / median length | 0 / 1 / 31 | 7 / 0 / 36 | 2 / 0 / 34.5 | 6 / 0 / 36 |
| games with a cheap fall (Crown / Clans / CW) | 34 (14 / 7 / 20) | 16 (6 / 2 / 10) | 27 (5 / 9 / 18) | 20 (3 / 11 / 8) |
| capitals taken by Crown / Clans / CW (cheaply) | 52 / 19 / 47 (18 / 7 / 16) | 56 / 18 / 34 (8 / 7 / 3) | 63 / 27 / 27 (18 / 8 / 6) | 60 / 28 / 23 (13 / 5 / 4) |
| pairs: Crown-CW, the Crown (median) | 42% (22) | **38%** (24) | **36%** (24) | 46% (24), 6 unfinished |
| pairs: Clans-CW, the Clans (median) | **37%** (20), 3 unfinished | **40%**, 23 of 58 (21), 2 unfinished | **39%** (20.5), 4 unfinished | 44% (22), 10 unfinished |

**What the three showed.** The cover works: cheap falls 34 to 16 at full strength. But in today's games the Candlewake win by those
walk-ins: they took 16 capitals cheaply before, 3-6 after, and their wins fall from 35% to 18-28% while the Crown, who takes capitals
by force, rises to 42-45%. A stronger cover also stalls games (7 unfinished, median 36) and costs the Clans most at full strength (the
cover keeps their Fang's recruits at home). A longer reach for the Candlewake's own host (try 3) made them turtle, not win. So the
cause is real, but closing it needs a counterweight for the Candlewake's attack or the Crown's, which is not an AI distance; no fourth
guess was made.
