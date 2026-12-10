# The computer still leaves its capital open in two-player games

**What a player sees:** in a two-player game, the computer can march its main army off to besiege a fort two moves from home while a
smaller enemy army walks into its capital behind it.

**Evidence:** newcomer rounds 8 and 9 (games of three) both found that a capital falls while its host is away. The run's capital-cover
fix (lane cwhost, 0370166) makes covering the capital beat the siege pull for every computer seat, **in games of three only**
(`EliminationRules.in_play`), so that two-player games replay byte for byte. 60 games of three (seeds 1-60): a capital fell to an army
smaller than its seat's forces elsewhere in 38 of 60 games before the fix and 33 after (by loser: Crown 15 to 12, Clans 8 to 7, the
Candlewake 20 to 21). The cover reaches only armies within 2 moves of home; a host further away still can't come back in time.

**Suggested fix:** (1) run the same cover rule in two-player games and re-record `main_records`, `m5_base_records` and the
`cw0_legacy_digests` it moves, in the same commit, with proof that it is the only cause; (2) a "don't leave" rule: the host doesn't
march more than 2 moves from an under-covered capital while a rival army that could take it is within reach. Measure with
`tools/autoplay/three_way.gd` (its cheap-capital-fall count) and `tools/autoplay/pairs.gd` (C3, W5).

playtest: as the Crown against the Candlewake computer, wait for its host to leave and walk a small army into the Long Vigil.
