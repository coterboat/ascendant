# "More" sits over a card's last line

**What a player sees:** on province and army cards at rest, the "More" control covers the last line of text.

**Evidence:** run log 12-09; visible in round 6's shot t20 (the army card's last line "Swap commanders..." under "More").

**Suggested fix:** give the card a strip for "More" (about one line of height). To keep "facts in view at 125%", drop the Neighbors
line from the province card at rest (it stays one click away). Alternative: move "More" outside the card.

playtest: open a province card and an army card at 1600x900 and at 125%; every line is readable and More is clickable.

**Status 12-17 (tickets lane, branch claude/ascendant-tickets-1217):** built (cbae1ee): "More" now sits in the selection card's header row, over no line. The strip and the tab outside the card were tried and dropped (run log, For Alex 5).
