# Marching into your own walled fort means fighting alone outside the walls, and players keep losing armies to it

**What a player sees:** an army marches home into its own fort or capital; a rival army arrives the same turn; the marching army meets
it outside the walls, alone (the garrison stays in unless it sallies), and is lost. The garrison inside does not help.

**Evidence:** four newcomer rounds in a row: round 8 (a relief of 8 wiped outside the Long Vigil before the storm), round 9 (lost 23 for
3), round 10, round 11 (a 17-army walking home into the Long Vigil lost 15 of 17; 43 into Ashgate forecast "arrives alone, outside walls
... all 43 fall"). The forecast has said so since lane r8fix (7ce8485), on the card's first line when a rival can arrive, and the battle
report says why; round 11 still lost armies to it.

**What the rule does (checked, 12-10):** it is the siege design as written (design/M3C_SIEGES.md §3.1 and §3.6): the garrison is the
owner's armies that were in the province at the start of the turn; the owner's armies arriving this turn are outside the walls (a relief
army). If no enemy is there, they just go in. If an enemy is there or arrives too, the arriving army meets it in the open, alone, unless
the garrison is ordered to sally with it (the move preview into your own besieged fort offers "The garrison comes out to join you",
ticked by default). An arrival at a fort that is not besieged yet has no such tick: a rival arriving the same turn meets it outside,
alone. `tests/test_round8_fixes.gd` stages it (a garrison of 20 stays out of the arriving army's fight).
**What the preview says (checked on round 11's turn-30 shot, then sharpened):** the card's first line, before the order is given, was
"Ashgate: arrives alone, outside walls / if the Crown's ~32 in 2 armies come: / likely loss 0/24 · all 43 of yours fall", and the hover
says it fights "on its own, before it can join the garrison". It now leads "Ashgate: fights outside, alone first" (a relief: "outside
the walls: fights them alone"). The player still marched: the words are there, the rule surprises.

**The question for the owner:** is this the rule you want? A first-evening player reads "march into my own fortress" as "go inside".
Options, my pick first: (a) an army marching into its own walled fort goes inside and joins the garrison unless the walls are already besieged (then it
is a relief and fights outside, as now); (b) keep the rule and make it an order the player chooses ("Relieve: fight outside" vs "Enter:
only if no enemy arrives"), with the default the safe one; (c) keep the rule and make the warning louder (red, before End turn). (a)
and (b) change resolution and move every record that has such a march (re-record with proof).

playtest: march an army into your own walled capital while an enemy army can reach it the same turn; read what the forecast says before
End turn and what happens.

**Status 12-17 (tickets lane, branch claude/ascendant-tickets-1217):** already ruled and built on 12-11 (an arriving stack fights beside the garrison; run log 12-11). The options and their measured numbers are in docs/tickets-1210/15-options.md; recommendation: keep the 12-11 rule.
