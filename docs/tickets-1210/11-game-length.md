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
