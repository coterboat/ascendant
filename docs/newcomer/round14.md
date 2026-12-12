# Newcomer round 14 (12-12): the Crown in a game of three on Noonfork, after ticket 16

A fresh AI player who never saw the code played bec5c86 (ticket 16 merged; suite green) in a frozen worktree, through tools/qa/play/play.sh only, briefed only to play (not told what was fixed). The machine restarted after turn 30; `play.sh start` makes a fresh user folder, so the save was not there to continue (the harness, not the game). Shots in round14-shots/ (JPEGs; the report names them .png).


## 1. How far I got
- I played **30 turns** (I was giving turn-30 orders). Then **the machine restarted** and the game window went away. That was not a game crash.
- After I ran `start` again, the title had no Continue. Load game said "No saved games yet" (after_restart_no_saves.png). The autosaves did not survive the restart, so **I could not finish the game**. Nobody had won yet.
- Where things stood: on turn 19 I knocked out the **Thornmane Clans** by storming their capital Fangridge (t20_rival_out.png). From turn 20 it was me against **Candlewake**. Turn-22 standings (012553_t22_st.png): me 11 provinces, +90 land, 96 fighters. Candlewake 7 provinces, +54. Then Candlewake's ~80-fighter army, led by their ruler, beat my 39 at Ashgate on turn 28 and took Ashgate and Bramblewood. On turn 30 I was sending ~82 fighters at Gloamwood to head for their capital, the Long Vigil.
- Time per turn: about 1–3 minutes of my orders, plus ~25 s for the turn to resolve. Turns with recruiting at two forts and 4–5 army moves took about 3 minutes, mostly clicks.
- `errors` never printed an error line at any check (turns 5, 9, 13, 19, 24, 28).

## 2. Broke
- **The Storm checkbox moves.** On army cards with a Recruit button (an army standing in its own fort), "Storm now" sits at 313,179. On other cards it sits at 212,179 (t22_storm_button_moves.png). I clicked where it usually is and hit something else.
- **I got a Storm order I didn't mean to give** (turn 26, t26_unwanted_storm.png). I sent three armies at Ravenhold. The tray then showed "3 Storm Ravenhold" for an army I had only meant to march. I had to remove it with the tray's x.
- **The army plates shift under the cursor.** After I gave one army at Ashgate an order, the plates rearranged (an arrow was added and the 8-plate moved), so my next click picked the wrong thing (t27_plates_shift.png). It happened again with the "+2/+4 armies" stacks: hovering the chip unfolds plates above it, and their positions change between hovers.
- **Escape, then a click on the map, jumped the camera.** On turn 22 I pressed Escape to cancel a march preview and clicked an army plate. The view jumped far to the south-west and opened the card for the Long Vigil, an enemy capital (t22_escape_then_click_jumped.png). I had expected my army to be selected.
- **I opened a battle replay by accident.** On turn 20 the floating "Watch" button for last turn's battle sat on top of my army plate at Fangridge. Clicking the plate opened the replay (t20_misclick_watch.png).
- **The battle numbers don't add up.** On turn 28 the report said "Aurel Crown lost 18 of 39 fighters" (t29_report.png), but all 39 were gone from the map (t29_ashgate_lost.png). An earlier warning on the army card said "if your side breaks, every fighter there is lost". The report never says the other 21 died when the side broke. As a player I read "lost 18" and went looking for the other 21.
- **A small draw glitch on turn 2:** stray order-number badges were left on the map near armies whose orders I had already changed (t02_stray_badges.png).

## 3. Confused me
- **Merge costs the turn.** "Merge all into ... · no march" did say it on the button, but I didn't take in that the merged army couldn't also move that turn. I lost a turn twice.
- **Siege vs storm.** Marching onto a walled enemy province gives a siege by default ("no battle at Fangridge this turn"). You must tick "Storm now" to attack. The card explains it well, but in AoW4 or Total War moving onto a city means attacking, so I expected that here too.
- **Walls fall slowly.** The forecast says "walls drop by 3 a turn". I didn't know how much siege camps and troop numbers speed that up until I read the long card text. That was useful, but long.
- **Why I lost Grimtor on turn 14** (t14_grimtor_lost.png): I only found out from the turn report. The map didn't make it obvious.
- **Armies vanished after the lost battle** (see Broke). The only explanation was the earlier pre-battle warning.
- **Too many words, some unknown.** "Wake-Line / Deep Wake / Cold wake / the dead rise here / Combwarden" appear on every Candlewake province card. I never learned what they mean for me as an opponent, only that their armies "keep their flame" there.
- **No research once the tree is done.** From turn ~20, Research said "nothing left". That's fine, but I didn't know whether the gold that had gone into research would now go somewhere else.
- **Magic: 5 spells your ruler casts.** I never understood whether I had to do anything there. The spells seemed to be cast automatically (Far Sight showed up on Crownkeep), and I didn't know which ones or why.

What the help got right: hovering anything gives a long, precise tooltip. Codex is reachable with right-click/F1. Before every march there is a forecast with odds ("likely win 24/24", "likely loss 0/24 · 80 fighters to your 31"). It answered almost every "what will happen" question, and it was right every time, including the Ashgate disaster.

## 4. Dull or annoying
- **Recruiting takes too many clicks every turn:** click the capital, Recruit, Max on Knights, then the same at each other fort. There's no "repeat last turn's recruits" and no global recruit screen. With 4–5 forts that was most of my clicking.
- **Moving a stack of 5 armies is 5 separate select-March-click cycles**, each with hovering the "+4" chip to unfold the plates. A "select all armies here" or a drag-box would help a lot.
- **Tooltips are walls of text.** The province tooltip runs 8–10 lines of the same boilerplate ("On the board: Player 3's province: Gold wash and inner border, triangle emblem...") every time. After turn 5 I only wanted the top 2 lines.
- **Tooltips cover the map.** A big tooltip often hid the province I was trying to click (e.g. 012811_t23_c.png). I had to move the mouse away and come back.
- **Each turn resolves in ~25 s.** Acceptable.

## 5. Liked
- **Forecasts on hover before you commit:** odds, fighters on each side, terrain bonus, "if the Candlewake's ~52 come too: likely loss". This is the best thing in the game. I always knew the risk.
- **The order tray at the bottom** lists every order with an x to cancel it, and End turn shows "N orders". That makes it clear and reversible.
- **The red warning on army cards** ("Danger, if they attack you here: likely loss") and the error text for impossible orders ("Hollowcross is not next to Crownkeep. Armies move one neighbouring province per turn. King's Roads add a second..."). Very clear.
- **The battle replay** has a "Why did that happen" side panel and a timeline. The turn report has a "Battle of the turn" with a Watch button.
- **The Standings popup** (012553_t22_st.png) says plainly how a 3-player game is won and that there's no diplomacy.
- **The "You put a rival out" banner** (t20_rival_out.png) felt great.
- The map looks good and reads well: owner colours, ≈ numbers for enemies glimpsed through fog, ghost plates for "last seen".

## 6. With three players
- **Who was winning:** yes, once I found **Standings** (top right). It gives provinces, land income and fighters seen, and says "Most land: you". The top bar always shows both rivals and their status ("Out, turn 19"). I'd have liked a small always-visible score instead of having to open it.
- **Did the other two fight each other?** Partly. Standings said "The Candlewake took a province from the Clans (last on turn 14, Redfallow)", so yes, a little. Mostly the Clans fought me in the east until I finished them. I couldn't see their fights directly through the fog.
- **How to win:** clearly explained in Standings: last faction standing, and holding someone's capital at the end of a turn puts them out. I understood it by turn 7.

## 7. Top 5 changes
1. **Keep saves across restarts, and offer Continue on the title.** After the machine restarted I lost a 30-turn game with no way back.
2. **Make battle results consistent.** If a broken side loses everyone, the report should say "lost 18 in the fight, the other 21 were lost when the army broke", not "lost 18 of 39" while the whole army disappears.
3. **Make stacks of armies easy to handle:** one click to select or move every army in a province, and plates that don't move under the cursor after an order. That would remove most misclicks and most of the clicking.
4. **Keep buttons in fixed places** ("Storm now", March, Cancel), make Storm an explicit opt-in that can't be set by accident, and keep floating map buttons like Watch off army plates.
5. **Shorten tooltips:** show 2–3 key lines on hover and put the full text behind a hold-Shift or the Codex. Also add "repeat recruits" or a recruit-everywhere panel.

Shots are in this folder (the names above match the files).
