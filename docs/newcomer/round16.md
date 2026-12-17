# Newcomer round 16 (12-17, the tickets lane's last step)

A fresh agent (Age of Wonders fan, no source access, `tools/qa/play/`, session `round16`, Normal AI, defaults) played the real window on branch
`claude/ascendant-tickets-1217` at 2edd062 (tickets 01, 05-10, 16 and the first step of 02 in). Its own report and 18 shots are in
`docs/newcomer/round16-shots/` (`report.md`). Not steered toward the tickets.

**How it went.** 18 turns, 3-6 minutes each (this box renders in software: clicks needed 10+ s), lost on turn 18 when the Clans (~58 fighters)
stormed the capital. No crash, no freeze; `errors` showed only the renderer's three AA lines, "VK_KHR_surface" and "err != OK".

**Seen working in the real window.** The "Skip playbacks?" offer (ticket 06) appeared on its own and was read as fine ("the Skip playbacks popup
on T9 was fine"). "More" (ticket 05) was never mentioned as a problem. Order forecasts, the Chronicle's gold line, the Oath preview, watchable battles
and the Rulers screen were liked.

**Findings, worst first, and what was done**

| # | finding | action |
|---|---|---|
| 1 | Lost a whole army on turn 6 marching where the Clans' ~4 could arrive too: the card said "likely win 24/24" first and "if the Clans' ~4 come too: likely loss 0/24" second; the player read the first. | Not changed (it is the arrival-forecast wording, ticket 15's neighbourhood and the owner's rule; a size-of-the-change call). Recorded below. |
| 2 | No warning before the Clans were at the gates: only "≈25", "≈40" plates on turns 12-16. | Ticket 16's odds marks and strength hover now exist (they were not in play: no army selected near them). A threat timeline is a new feature; not built. |
| 3 | "No repeat last turn's recruits": the button from ticket 02 exists but sat under the recruit rows, below the card's fold, so the player never saw it. | **Fixed**: it is above the rows now (present all turn, so no row moves under the pointer). Test updated. |
| 4 | Recruits form a new army every turn; merging by hand. | The full rally point (ticket 02), not built: For Alex 6. |
| 5 | Hover tooltips are huge and one covered the top toolbar (`t07_tooltip_overlap.png`). | Not fixed; pre-existing, a layout pass of its own. |
| 6 | The tray showed ghost circles "1 2 3" and new orders "5-7" after a plan changed (`t18_relief.png`). | That is ticket 01's gaps working as built (a hollow number where a cancelled order was). Judged a cost of ticket 01 for a first-time player; the hover explains it. Alex's call (For Alex 1). |
| 7 | Fort panel: a long scroll, the Sally checkboxes far from their odds; a forecast "likely win 19/24" lost 38 against 58 and the report did not say what differed (Briarwardens arrived too). | Not fixed; the forecast already counts known arrivals, so the miss is worth its own look (a ticket). |
| 8 | Clicks looked like misses during slow frames (no pressed state). | Software rendering on this box; not changed. |
| 9 | Research and Magic: no first-turn nudge; spells are cast automatically in battle and nothing said so early. | Not changed; a guide-text change for the owner. |
| 10 | "+5" / "Max N" next to each recruit unit unclear at first. | Not changed (their hovers say it). |

**Proposed tickets from this round:** (a) lead the march card with the worst arrival case, (b) a "the Clans can reach your capital in N turns with about M"
alert before the turn they arrive, (c) why a "likely win" sally+relief lost (what arrived that the forecast did not count), (d) tooltip size and the
toolbar overlap, (e) the first-turn Research/Magic nudge.
