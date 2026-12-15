# The computer overrates walls when it holds a small garrison

**What a player sees:** the computer keeps a small garrison behind walls and calls the defence "likely win, 92%", then loses the
relief battle and the storm.

**Evidence:** the run log 12-09 (midday, lane ai / round 4): the capital-cover fix works around it; the fort-defence odds themselves
were left as they are.

**Suggested fix:** make the computer's defence estimate use the same storm and relief sequence the resolver plays (relief battle
first, then the storm at the walls' current state), not the walls alone; add a test of a 6-man garrison against a 40-man siege
whose estimate must fall below 50%.

playtest: besiege the computer's fort with a much larger army; it should sally, call relief, or abandon rather than sit and lose.
