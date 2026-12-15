# Newcomer round 7 (12-10): the Crown against the Candlewake computer

A fresh AI player who never saw the code played the build at 89e96ca (round 6's teaching fixes, the forecasts and standings merged;
before lane cwhost) in a frozen worktree: the Aurel Crown (human) against the Candlewake (Computer, Normal), two players, the default
map, 1600x900. They ticked the "Candlewake (preview)" box to pick them. **Won on turn 31** by taking the Long Vigil; 19 battles, 14
provinces to 0. 0 crashes, 0 error lines (checked on turns 10, 14, 19, 23, 27, 30, 31). About 2-4 minutes a turn plus ~10 s to open the
plan and 35-45 s to resolve. Shots: the director's scratchpad `newcomer7/`. (The player notes their memory of turns 1-20 is from notes.)

## Broke
- End turn opens the Plan; the turn ends on "Seal the orders · End turn". On turn 2 they scrolled the Plan and couldn't find it.
- First click on a province sometimes only showed the forecast; on turn 30 the next army stayed selected and clicks went to it (an
  unintended "March: pick a province" mode). Clicks landing late (Chronicle opened a few seconds after, a Max needing a second press).
- A tooltip stayed after the mouse left (turn 14).
- The greyed Sunstone Adepts recruit tooltip says "can be recruited once the Aurel Crown knows a spell..." twice (turn 10; confirmed).
- Candlewake portraits are letter cards in battle reports (expected: art waits on the owner); a trait reads "Pall (Wickwardens)" on a
  report that lists Combwardens.
- A small numbered badge on the map with no hover (turn 3).

## Confused me
- **The Candlewake as an enemy were never explained.** Lore only by digging (research list, codex via F1). Their flame, harbours, the
  Wake spreading, rituals and the dead rising were never visible on the map or announced; the end screen revealed they had Raise the
  Snuffed, Candlemass and Draw the Warmth. "Fighting them felt like fighting any other faction with odd unit names." They expected a
  "how they fight / how to beat them" card on first contact.
- A province forecast "likely win" next to the army card's "Danger ... likely loss": two scenarios (you attack / they attack) that read
  as a contradiction.
- "Army disbanded" in the Chronicle (turns 14, 19, 29) with no reason (the shells left by merges); "1 ruler lost" on the end screen,
  never noticed in play.
- Engines don't follow a merge unless "Send engines" is used (only in the merge tooltip).

## Dull or annoying
- Merging every turn (select, scroll the card, Merge all); recruits as a new army each turn, marched forward by hand; the waits; the
  long army card with Merge and Split below the fold.

## Liked
- Forecasts on hover ("won 24 of 24", siege timelines, reasons); battle reports that say why; readable order cards, the numbered tray
  and the plan's gold; siege camps and breached walls on the map; the Chronicle's categories.

## Felt unfair
- The Candlewake computer on Normal turtled in its capital with 100-130 while the player took the map; it sallied once and lost 118
  against 9. Shield Wall strong ("turned aside ~210 damage"); a Sunspear and Knight doom stack beat everything; no retreats makes one
  big win decisive.

## Top 5 (theirs)
1. Introduce the Candlewake on first contact and make their mechanics visible (flame, harbours, Wake spread, rituals, rising dead),
   with how to fight them and map markers when these happen.
2. One-click end turn (or the Seal button where End turn is); fix clicks landing late or on the wrong target.
3. A rally point or auto-forward for recruits, and a one-click merge on the map (drag one army onto another).
4. Real Candlewake portraits; trait names that match unit names.
5. One clearly labelled forecast for "if you march" and "if they attack you"; explain "army disbanded" and a ruler lost when they happen.
