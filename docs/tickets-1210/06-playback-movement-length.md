# The end-of-turn Movement playback can run 30 s

**What a player sees:** with many big armies marching, the Movement part of the end-of-turn playback takes up to 30 s; round 6's
player skipped the playback every turn.

**Evidence:** run log 12-09 (lane turn capped playback movement at 4 s in most cases; the long case is the plan's own length).
Round 6: "Playback after every End turn ... skipped it every time; the game doesn't remember that."

**Suggested fix:** cap Movement at about 8 s at 1x by speeding columns past that; remember "skip playback" as a setting the first
time a player skips three turns running (asking once).

playtest: a late game with 10+ armies marching; Movement plays in under 8 s, and skipping three times offers to remember it.

**Status 12-17 (tickets lane, branch claude/ascendant-tickets-1217):** the Movement cap is already in (4 s at 1x, Armies.MOVE_CAP, since round 5; measured). Built the other half (b6760a5): after three skipped playbacks the game offers once to skip them, Settings > Turn playback > Skip it.
