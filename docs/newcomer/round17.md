# Newcomer round 17 (12-22): a three-player new land

A model's playtest, not a person's. A fresh agent with no source access played the real window through `tools/qa/play/` at dccdebc: New game, map
"New land for three", defaults, Normal computers. Its report is `round17-shots/report.md` (it cites PNGs; the main shots are kept here as JPGs).

**How it went.** Eight full turns, then it ran out of tool calls at the start of turn 9. Nobody had won. No crash. It never opened the Ruler,
Magic, Lenses, Turn report or Fort panels, and never reached a siege or the land win.

| # | finding | action |
|---|---|---|
| 1 | Turn 2 could not be ended: the Plan opened without its Seal button. | **Fixed, cause likely but not proven.** On its first open the Chronicle's Read page asked for 1,819 px, because its wrapped lines were measured before they had a width; now 194. Every such line is also capped. The missing button itself was never reproduced. |
| 2 | A joint attack reads "likely loss 0/24" until the last army is ordered. | **Fixed**: "with 3 others here: likely win 24/24" on the first army's march. Your ruler is never counted. |
| 3 | A stack has to be ordered army by army. | **Built**: once one army has its march, "Bring the other 3" on its card sends the rest (never the ruler), each with an order of its own. Picture: `../cloud-run-1221-shots/02_bring_the_others.jpg`. |
| 4 | A tooltip stood on the map all turn. | **Fixed**, reproduced on the old build in the real window and gone on the new one: a drag begun on a province's plate left the keyboard tip up. Any mouse press ends it now. |
| 5 | Gold numbered circles are both orders and news. | Not changed: both are the design's. Proposed: news without numbers on the board. |
| 6 | A notice, a card and the Chronicle all open at the start of a turn. | Not changed. |
| 7 | Province tooltips hide the neighbours. | **Shorter** over the land: how the board draws it is left out (the "?" and the plate's own hover keep it). |
| 8 | A 5 in 24 attack looked like any order in the Plan. | **Fixed**: a likely loss is red there. |
| 9 | "In sight now", then "not seen yet". | **Fixed**: "last seen turn 4". Starts again after loading a save. |
| 10 | A garrison "besieges" its own hold. | **Fixed.** |
| 11 | Banner and soldiers blue, but red on the map. | Not changed: seat colours are the design's. |

**Liked:** battle reports that explain a loss, warnings that a rival may arrive too, the capital and ruler warnings, the guide, route arrows.
