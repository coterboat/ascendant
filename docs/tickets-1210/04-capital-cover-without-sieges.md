# The computer's capital cover runs only in games with sieges

**What a player sees:** nothing in any game the screens make (they all have sieges on). In a game with sieges off (tests, custom
setups) the computer can still leave its capital empty with an enemy near.

**Evidence:** run log 12-09 ("The computer's capital cover runs only in games with sieges"). Extending it moves `main_records` and
`m5_base_records`.

**Suggested fix:** run the capital cover in every game, and re-record `main_records` and `m5_base_records` in the same commit with
proof that this is the only cause (the fixture matches on the commit before).

playtest: a game with sieges off; march an army next to the computer's empty capital; it brings an army home.
