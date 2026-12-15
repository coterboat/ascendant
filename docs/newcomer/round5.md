# Newcomer round 5 (12-09, afternoon)

A fresh AI player who never saw the code played on the build with round 4's lanes merged (battle viewer, recruit rows, plates, tray,
order lines). Aurel Crown vs the Thornmane Clans on Normal, 1600x900, at least two armies in the field, loaded the turn-6 autosave
once. **Lost on turn 23** (capital stormed, 13 provinces to 1). 0 crashes, 0 error lines. About 25-30 s per turn to resolve; 3-4 minutes
per turn with play. "Would I play a second game? Probably yes, once": the numbers are shown everywhere, but the game felt like a
15-turn decline with no hint how to stop it.

Shots: the director's scratchpad `newcomer5/` (15 files; raw set in the play session folder).

## Broke
- A tooltip on an enemy army in clear sight reads "6 fighters ... = Fighters: 0" (turn 14); another says "about 0" (turn 17).
- An enemy plate "Ruler +3" was about 50 fighters: "+3" reads as 3 more men, not 3 more armies.
- Escape sometimes closes the popup, sometimes opens the Menu (turn 22); once the "Danger at Crownkeep" box stayed up.
- First click on the Research button with its "pick one" alert did nothing (turn 19); Far Sight's Cast needed two clicks (turn 4);
  clicking a "+2" plate sometimes selected another army.
- During turn 23's playback, before the storm played, the capital already showed "Citadel: breached · re-forms in 4 turns".
- Game over says "2 rulers lost" after a reload; only one died in the kept game.
- The greyed Siege Ram tooltip repeats a sentence.

## Confused me
- Own army "Rough strength: 312" vs enemy "≈50" fighters: no common measure.
- Nothing said that losing the capital ends the game, not even the turn-23 Danger box.
- "Likely loss" from turn 18 on with no why and no suggestion (their numbers, their curses, what counters them).
- Curses (Bloodrot, Blood Moon): reported clearly, no counter found; Sanctum Ward's prerequisite only in the research tree.
- Sally panel: the choice and "Nobody sallies" default were under a long scroll.
- Tooltips are long (the danger one is a wall).

## Dull
- Start of turn: popup, Chronicle over a third of the map, playback: 3-4 dismissals. Playback slow at 1x.
- Recruiting at one citadel every turn: wanted "repeat last turn's recruits".
- End turn then "Seal the orders · End turn": two steps.
- Danger lines repeated on every army card in a province.
- Order circles pile up (1-19 yellow circles over Stonegate and Westwatch).

## Liked
Forecasts on everything, the order tray, research and ritual previews, Chronicle "Needs you", "What the computer was thinking",
simultaneous turns, the undying ruler and Oaths. Map and game-over screen look finished.

## Top 5 (theirs)
1. Say plainly, early and in the Danger warning, that losing the capital loses the game.
2. When the forecast says "likely loss", say why and suggest a counter.
3. Cut start-of-turn friction; Escape behaves the same everywhere.
4. One strength measure for both sides; fix "+3".
5. Faster recruiting (repeat last order).
