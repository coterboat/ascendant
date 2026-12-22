# Newcomer round 16 (12-22): a game of three won by land

A fresh agent that never saw the code, playing 09aba27 with `tools/qa/play`. Its report as written, below; the shots it names were not
kept except the three in `docs/cloud-run-1222-shots/newcomer-hold-and-win.jpg`. What was fixed after it: `docs/cloud-run-1222-landwin.md`.

Aurel Crown (Human) v Thornmane Clans and Candlewake (both Computer, Normal), Noonfork, everything else as it came.

## 1. How far I got
- Whole game played. **I won by land at the end of turn 27** ("Aurel Crown wins by land", t27_after.png).
- About 2 h 10 min in all, 4 to 5 minutes a turn. Most of that was waiting on a slow machine, so it says little about real pace.
- Shape of it: my ruler died on turn 7 (t7_next); I reached 13 provinces on turn 14; I was hit from both sides and fell to about 5 by turn 16; I climbed back, took the Clans' capital on turn 25, and had 13 again on turn 27.

## A. How and when did it end, and did I understand why?
- Turn 27. The end screen: "Held 12 of the 18 provinces, two turns running", then "they held 12 or more of the 18 provinces at the end of two turns running (turns 26 to 27; 13 now)" (t27_after).
- Yes, I understood it, and I expected it. The turn opened with "Hold on and you win. You hold 13 of the 18 provinces. If you still hold 12 at the end of this turn, you win the game by land. You can lose 1 province and still win." (t26_next). The top bar said "You: 13 (12 wins), last turn".
- I had seen the same message on turn 14 (t13_next) and did NOT win then, so I trusted the rule but not my safety.
- The Candlewake was still alive with 5 provinces and about as many fighters as me (92 v ~97 seen, t27s). The win is clear, but it stops the game before the last big fight.

## B. Ways to win or lose I knew, and where I learned them
| Way | First learned |
|---|---|
| Last faction standing wins | New game screen, once Noonfork and three seats were set, before turn 1 (n5) |
| Hold 12 of 18 provinces at the end of two turns running | Same paragraph (n5): "There is a second way to win, by land". Again on the Standings hover, turn 1 (t1c0) |
| Lose your capital and you are out | Same paragraph; also "Capital: yours; losing it puts you out" on my capital's card, turn 1 (t1c0) |
| Draw if the last two fall in the same turn | Same paragraph (n5). I never saw it again |
| A rival can win by land against me | Never told outright. I inferred it from "Your rivals are told too" on turn 13 (t12_next) |
| Losing my ruler does not lose the game | Only when it happened, turn 8: "The Ever-Regent cannot truly die and re-forms at Crownkeep" (t7_next) |

**The help page gets this wrong.** Codex > How to play, which I opened on turn 3, says only "You win by capturing the enemy capital." (codex_how2). There were two enemy capitals, taking one did not win, and the way I actually won is not mentioned.

## C. Warnings in the last five turns (23 to 27)
- **23:** "Province lost · War horn: the Clans' armies ≈36 can reach your ruler at Ravenhold; yours there 27 ... won 0 of 6 test battles" (t22_next). Early enough: I reinforced, and they did not attack.
- **24:** "You are close to a win by land. You hold 10 of the 18 provinces" (t23_next). True and useful. But my 20 at Redfallow faced 47 ("won 0 of 6"), and I only saw that by clicking that army (t24c). Nothing at turn start said so.
- **25:** "2 provinces lost" and a "Highgate is besieged ... walls reach 0 at the end of this turn" card (t24_next). Early enough: I relieved it that turn.
- **26:** "You put a rival out · You are close to a win by land" at 11 (t25_next). Good. My army at Midfold faced about 70 ("won 0 of 6"), again only seen by clicking it (t26b).
- **27:** "Hold on and you win ... You can lose 1 province" (t26_next). Clear, a full turn ahead, and I acted: I sent 13 Knights at empty Bramblewood for a spare. It did not say where I might lose land. Empty Midfold sat beside about 80 Candlewake.

**The real failure was turn 14, not the end.** The same cheerful "You can lose 1 province and still win" showed while three of my armies were in red "Danger" text (t14m: Redfallow and Ravenhold "won 0 of 6"). "Needs you" listed only one card (t14_plan). I lost FOUR provinces that turn (t14_after) and four more the next (t15_next). I found the dangers only by clicking armies one at a time, and by then I had no good answer except recruits. The war horn sounds for my ruler; on the turn that decides the game it should sound for my land.

## D. Unclear, wrong or unfair about winning and who is ahead
1. **Wrong:** the "How to play" page, as above.
2. **Unclear:** "Most land: 7 (12 wins)" never says WHOSE. On turn 16 it read "Most land: 7" while I held 5 (t15_next, t16_plan: "Heavy Tithes +10 (2 for each province)"). On turn 11 I was tied at 7 and it read the same (t11s). When I lead at 10 it changes to "You: 10". A new player will take the number as their own.
3. **Unclear:** "(12 wins)" reads like twelve victories. "12 to win" would not.
4. **Unclear:** no count of my own land on the main screen when I am not close to winning. I had to hover Standings.
5. **Misleading:** "You can lose 1 province and still win", with no word on how many are under threat.
6. **Mixed message:** turn 26 said "Now it is you against the Candlewake: the last one standing wins", then straight after described winning by land "whoever is still standing" (t25_next).
7. **Felt unfair, but I can't call it so:** on turn 14 both rivals hit me at once, right after "Your rivals are told too". The game says there are no alliances. I could not tell whether they were reacting to my land count or just attacking weak spots, and nothing told me.
8. No sign anywhere of a rival nearing a land win; none came near in this game, so I don't know if I would be warned.

## 2. Broke
- **Turn 2, no button to end the turn.** I pressed End turn; the Plan opened with no "Seal the orders" button, while the main button said "Seal in the Plan →" (t2x). Clicking that did nothing (t2y). Closing the Chronicle and pressing End turn again brought the button back. Once only, but a new player could think the game was stuck.
- **Army plates float over the wrong province.** Turn 25: the Clans' "≈45" and "Ruler" plates sat beside Crownkeep, my capital, though the army was in Redfallow at the other end of the map (t25a against t24_next). Plates also jump about when you select things.
- Forests are covered in flat white blobs and look unfinished (t14_after). This may be this machine's software drawing.
- With the Chronicle open, the top bar covers my ruler's name (t14_plan).
- `errors`: only three start-up graphics lines (screen space AA, VK_KHR_surface, "err != OK"). No crash or freeze.

## 3. Confused me
- **Looking at a province gave an order.** With an army selected, clicking another province to read it sent the army there. Turn 19: my 16 Knights were ordered off to Highgate (t19b). Turn 20: 20 Knights to Oakenshaw (t20e). I spotted both in the tray at the bottom. The first tip says "click an army, then March", so I did not expect a bare click to be an order.
- **The storm forecast forgot the relief army.** Hovering Fangridge warned "if the Clans' ~47 come too: likely loss 0/24" (t25b). Once ordered, the text said "won 24 of 24 test battles; if you win, no fighter falls (you lose about 1%)" (t25d). I won, but went from 49 fighters to 32 (t26a).
- Marching on a fort besieges by default; fighting needs a separate "Storm now" tick. The line on the card explains it well, but only after the order.
- "Recruit refused" came as four identical cards for one lost fort (t15_next).

## 4. Dull or annoying
- Moving a stack of four armies took about four clicks and a scroll per army, every turn. This was most of my clicking. I wanted "march all".
- Province tooltips are huge and cover the map I am trying to read (t24c). Half the text describes border colours.
- The same news comes three times: pop-up, Chronicle card, and a second Chronicle card ("Hold on and you win" / "You hold 13 of 18: hold on and you win", t26_next).
- Research ran out by turn 22 ("nothing left").

## 5. Liked
- Odds before you commit ("likely win 24/24 · none fall"). It made attacking feel fair.
- The war horn about my ruler: plain numbers and a reason. It saved him on turns 18 and 22.
- "Relieve the siege: your garrison comes out with you" was added for me with one click (t15c).
- Orders numbered on the map, listed in the tray, each with a cross.
- The comeback. Seeing the Clans leave their capital nearly empty and taking it was the best moment.
- The end screen says exactly why the game ended, with turn numbers.

## 6. Top 5
1. On "Hold on and you win" turns, name the provinces that can be taken this turn, and by whom.
2. Fix "How to play": say both ways to win and what happens to a faction that loses its capital.
3. Standings chip: always show "You: N", name the leader, and say "12 to win".
4. Don't let a plain click on another province order a march, or ask first. And let me move a whole stack at once.
5. Fix the missing "Seal the orders" button, and keep army plates over their own province.

## How I played (for judging this test)
- The only repo file I opened was NEWCOMER.md.
- To save time I ran clicks in small batches, so I did not look at a picture between every click, and some shots I took were never viewed. Some mis-clicks may be partly mine.
- I watched almost no battles and skipped the turn playback, so I can't judge either.
