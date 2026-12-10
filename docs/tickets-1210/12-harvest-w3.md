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
