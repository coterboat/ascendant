# Newcomer playtest, round17: New game, map "New land for three", two Normal computers, all else default

## 1. How far I got
- **The game did not end.** I played 8 full turns and stopped at the start of turn 9 because I ran out of tool calls (I went over the 150 limit, to very roughly 190). No win or loss.
- State when I stopped: 5 provinces, 58 gold, +55 a turn, both rivals alive, 11 Clans fighters able to hit my ruler next turn (005505_t9).
- About 40 minutes, so roughly 5 minutes a turn. Much of that is the slow machine.
- Not tried: Ruler, Magic, Lenses, Turn report and Fort panels, merging, rituals, sieges. I skipped every turn playback with Space and only saw the opening of one battle. No opinion on those.

### The New game screen: did I understand it?
Mostly. Who plays what, difficulty, the six systems and the small map picture were clear (001436_newgame, 001507_ngdown). "Last one standing wins" and "win by land" are stated plainly. What was not clear:
- "Candlewake (preview)" tick box next to Swap seats: no idea on that screen what it was for. (After choosing the map, a line says its numbers may still change.)
- Choosing the map adds a third player and makes the form scroll, so the map choice is low down but changes what is above it.
- Hovering near the Map picker opened a page-long tooltip over most of the form. It talks about "Noonfork", which I hadn't picked, breaks lines mid-sentence, and ends "See Winning a game of three", which is itself (001458_maptip).
- The build screen after it is dense, but a preset was already chosen so I could just go on (001514_builds).

## 2. Broke
1. **Turn 2: the button that ends the turn was missing.** I pressed End turn; the Chronicle opened on Plan with my three orders, but the bottom of the panel (gold line, "Seal the orders - End turn") was blank. It stayed blank for about 100 seconds and five shots. Clicking where the button belongs, Space, "Seal in the Plan ->" and scrolling did nothing. Clicking Read and then Plan brought it back. (002621_t2plan, 002658_t3, 002717_t2seal2, 002730_s1; back in 002747_s3.) Turn 1 was fine (001909_plan), as were the later Plans I looked at. Seen once; I don't know the trigger.
2. **Turn 7: a tooltip stuck on the map for the rest of the turn.** After I zoomed and dragged the map, a white-edged Mossshaw tooltip appeared and covered my own armies. Moving the mouse, zooming, one Esc, clicking the sea and giving orders didn't remove it; a second tooltip drew over it. It was gone on turn 8. (004629_t7a, 004733_t7e, 004749_t7f, 004803_t7g, 005045_t7l)
3. **Rival status went backwards.** Turn 4: Thornmane Clans "in sight now". Turn 5: "not seen yet" (003405_t4, 003849_t5).
4. **Garrison tooltip contradicts the game.** The neutral army holding Nettleward is described as "It besieges Nettleward: it camps in the ring round the walls" (003005_t3b).
5. Crownkeep is washed almost pure white when selected at the far zoom (002444_t2drag).
6. `errors`: only three start-up/renderer lines (screen-space AA, VK_KHR_surface, "err != OK"). No crash.

## 3. Confused me
1. **A joint attack looks like suicide until the last order.** Turn 7: my first army on Hazeldown read "likely loss 0/24, whole army lost" (004733_t7e). With all four armies ordered it read "likely win, 24 of 24" (004957_t7j), and I won. Nothing at the first step said that sending the others would change it. I only guessed.
2. **Gold numbers mean two things at once.** My orders are numbered 1, 2, 3 in gold circles on the map. News items are also numbered gold circles on the map, at the same time. Turn 2 showed two 1s, two 2s and two 3s (002621_t2plan); turn 4 showed 10, 4, +4, 5, +3, 6, 17 round my capital (003405_t4). I worked out what the second set was only by comparing it with the Chronicle cards.
3. **"Nothing needs you this turn" above a likely loss.** Turn 4: I sent one Knights unit at odds of 5 in 24. The forecast did say so and that was my mistake, but the Plan listed it in the same gold text as a good attack, and "Needs you" said nothing (003805_t4i). I lost the army.
4. **My colours.** My banner and soldiers are blue, but on the map I am red and an enemy is blue (001634_map2, 002145_b3).
5. Ticks and crosses appear on provinces I couldn't reach this turn, right across the map (001750_marched). I first took them for "you can go here".
6. Picking an army out of a stack: the plates move when a different one is selected. I clicked where the Ruler had been and got the army already selected, with no change (003144_fan2, 003153_x1).
7. "heir in 2 turns" under the enemy capital from turn 2: never found out what it meant for me; I didn't look it up (002042_t2e).
8. Wrengrove looks as if it touches Nettleward but can't be marched to. The game answered at once: "Nettleward borders only Mossshaw and Crowgrove" (003620_t4e).

## 4. Dull or annoying
1. **Moving a stack.** Four armies going to the same place were four rounds of find, select, order, and the panel had to be reopened and scrolled each time (turns 6 and 7). A merge button exists but says "no march", so it costs a turn, and the ruler can't merge at all.
2. **Clearing the screen each turn.** Turns 4, 5, 6, 7 and 9 opened with a notice, a province card and the Chronicle together, covering over half the screen (003405_t4, 003849_t5, 005505_t9). I closed two or three things before playing.
3. **Huge province tooltips.** They hide the neighbours I'm choosing between, sometimes End turn too, and repeat the same paragraph about colour washes and mist every time (002323_t2hz, 004733_t7e).
4. Two presses to end every turn, with "Seal in the Plan ->" beside the real button. It can be turned off at the Plan's foot; I left it on.
5. One notice titled "Skip playbacks? - Research went on by itself" joins two unrelated things (003405_t4).

## 5. Liked
- **Battle reports that explain a loss.** I lost a 21-in-24 fight; the report gave the bad luck, when my side broke, and that this was one of the 3 in 24 (003421_t4rep). I was annoyed but not cheated.
- **Forecasts while hovering**, including "Likely loss if the Candlewake's ~7 come too". I ignored that on turn 5 and it happened exactly so (004122_t6).
- **Warnings with time to act**: "can reach Crownkeep in 3 turns", and the turn 9 war horn for my ruler (003849_t5, 005505_t9).
- The first-game guide: five short steps, one at a time (001750_marched).
- Standings states who leads and both ways to win (004220_standings).
- Clear refusals, clear route arrows, two-province moves on my own roads (004006_t5c).
- The battle scene looks good and has a "Why did that happen" panel (002222_b5).
- Three sides felt alive: the rivals took land from each other while I was busy.

## 6. Top 5
1. Make sure the Plan always shows its Seal button (turn 2 left me unable to end the turn).
2. Let me order a whole stack at once, and say on the first army's forecast what the odds are if the others come too.
3. Fix the stuck tooltip, and cut province tooltips to a few lines that don't cover the neighbours.
4. Stop using the same numbered gold circles for my orders and for news.
5. Open each turn with one thing on screen, not three, and flag likely-loss orders in the Plan.
