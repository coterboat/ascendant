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
