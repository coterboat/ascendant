# Recruits pile up as small armies at the capital

**What a player sees:** each turn's recruits form a new small army at the capital; recruits never join the ruler's army (the M2
design), so after a few turns the capital holds a pile of small armies to merge by hand every turn.

**Evidence:** newcomer rounds 1-2 (run log 12-09); round 6 again: "the same recruit clicks every turn ... no repeat last recruits".

**Suggested fix:** a rally point: an army (not the ruler's) chosen as the destination of a fort's recruits, who march to it on their
own and merge on arrival, shown as a dashed line from fort to army with its arrival turn. A new order type: needs the owner's
yes (it touches M2). A smaller first step: "Repeat last turn's recruits" on the recruit panel.

playtest: set a rally army, recruit three turns running; the recruits reach that army and merge, and the line says when.

**Status 12-17 (tickets lane, branch claude/ascendant-tickets-1217):** the ticket's small first step is built ("Repeat last turn's recruits" on the recruit panel, ab2fe20, f6915c0). The full rally point is not: it is a new order type that touches the M2 recruit design and the record; the sketch and the reason are in docs/cloud-run-1217-tickets.md (For Alex 6).
