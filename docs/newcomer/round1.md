# Ascendant: first evening, newcomer playtest (session n1)

All shots cited are in /tmp/claude-0/s/255754204332/scratchpad/newcomer1/

## 1. How far I got

- I played one full game: New game with default settings (Aurel Crown against Thornmane Clans, Computer Normal). On the build screen I picked a ruler build.
- **I won on turn 34.** My 56-unit army stormed Fangridge, the Clans' capital, after a long siege ("Aurel Crown wins", t34_results_win.png). Final count: me 10 provinces, Clans 4. 22 battles.
- Each turn took me about 3 to 5 minutes of real time: maybe 2 minutes of clicking orders, 20 to 30 s for the turn to resolve, and the playback after that. Recruiting is the slow part (see Dull).
- Around turn 21 the machine was restarted under me. That was not a game crash. I restarted with --resume and pressed Continue on the title screen. It loaded the turn 21 autosave fine, but the orders I had given on turn 21 were gone and I had to give them again. The Load screen says autosaves keep only the start of the turn, so that is expected.
- `errors` printed nothing at any point in the game (0 lines at the end).

## 2. Broke

- **Clicks in the recruit list land on the wrong unit.** After the first recruit, the list moves down because order/status lines appear above it ("Deepwood (palisade): 0 of 2", "Stonegate (keep): 0 of 4"). My next click at the same spot then hits a different unit.
  - t09_recruit_list_shifted.png: I got extra Sunstone Adepts when I meant Knights.
  - t20_wrong_unit_recruit_list_jumped.png: I got the wrong unit again.
  - t33_clicks_dropped_wrong_unit.png: I clicked Knights 7 times. I got 4 Knights and 1 Crossbowmen, and two clicks did nothing.
  - I had to take a screenshot after every single recruit click to be safe.
- **Close and End turn buttons move under the mouse.**
  - The Research/Magic dialog changes size after you pick something, so its Close button jumps. On turn 13 my Close click missed (t13_research_close_missed.png). It happened again on turn 16.
  - The End turn button slides right as the order tray grows (t11_end_turn_button_moved.png). On turn 11 my click landed on empty tray space.
- **Escape is inconsistent.**
  - On turn 4, Escape did not cancel march mode as the panel says ("Esc to cancel") (t04_escape_not_cancel.png).
  - On turn 33, Escape with nothing open brought up the game Menu. My next map click then landed on "Load game" and opened the load screen (t33_escape_opened_menu_load.png). Back + Resume kept my orders, but I nearly loaded a save by accident.
- **Stale and odd panels.**
  - After a merge, the army card just says "This army is no longer on the map" (t04_merge_no_longer_on_map.png, again on turn 30). It reads like my army died.
  - The march hint from the previous action stayed on screen (t02_stale_message.png).
  - Plan view showed order markers I didn't recognise (t04_plan_stray_markers.png).
- **The order badge numbers on the map renumber when you delete an order.** On turn 30 I removed an order from the tray, and the remaining badges shifted, so the next army I clicked was not the one I meant (t30_badges_shift_wrong_army.png).
- **The province tooltip covers the march forecast.** While choosing a march target, the hover tooltip for the province hides the "what will happen" box (t08_tooltip_covers_forecast.png). I learned to move the mouse onto the panel to read it.
- **A stray click queued a fortification I didn't want** (t25_accidental_palisade.png). Nothing asked me to confirm, and it cost gold.
- **Siege Ram recruit was refused** (t15_siege_ram_refused.png). It needs an army to carry it at the capital. I only found out after ending the turn.

## 3. Confused me

- **Marching onto an enemy fortress doesn't attack it.** For most of the game I thought marching into an enemy province was an attack. Marching onto a walled province only starts a siege. Storming is a separate toggle, "Storm the walls", on the army card, and I only found it on turn 21 (t21_storm_is_separate_order.png).
  - The march forecast does say "besiege the keep … storm now: likely win" (t07_stonegate_88pct.png). I read that as "you will win this battle".
  - On turn 8 I lost Stonegate's fight anyway (t08_stonegate_lost.png). The province showed 0 garrison and still had a fight (t08_zero_garrison_still_fight.png).
  - A first-timer from AoW4 or Total War expects marching into an enemy town to start the battle. This needs to be said loudly the first time.
- **I couldn't see why whole armies were wiped out.**
  - Turn 11 at Wildmoor: "5 of 13 fell", yet the army was gone (t11_wildmoor_lost.png, t11_army_destroyed_5of13.png).
  - Turn 18 at Fangridge: "8 of 22 fell", then the whole army was destroyed (t18_army_lost_8of22.png, t18_fled_destroyed.png).
  - The report eventually says the rest fled and were caught. Nothing in the forecast warned me that losing means losing everything.
  - The battle report's "Why" section helped, but only after the loss.
- **The garrison sallied out while I was besieging.** Turns 17-18: I parked 22 units next to Fangridge and the garrison came out and beat them. The siege forecast only says "Waiting … a sally or the breach" in small text. Later, at turn 32, I hovered Fangridge and saw a garrison of about 210 (t32_fangridge_210_garrison.png). Before that I had no idea how big it was.
- **The forecast doesn't count orders I've already queued.** On turn 30 I queued a merge (13 joining 33). The Fangridge forecast still said "storm now: likely loss", as if the merge wasn't happening (t30_forecast_ignores_merge.png). Same thing on turn 26: "likely win" (t26_fangridge_forecast_likely_win.png), and then a battle went badly the next turn (t27_fangridge_relief_ambush.png).
- **I lost a province without noticing.** On turn 20, Stonegate was taken by the enemy (t20_stonegate_taken_silently.png). I only noticed from the map colour. Same with Bloodfen on turn 29. The chronicle lists it, but by then I had dismissed it as I do every turn.
- **Research piles up silently.** The Research button said "choose: N waiting" and the number grew past 20 before I realised each one needed a pick. By the late game it said "nothing left" and I'm not sure what I missed.
- **Tooltips are walls of text.** Siege Ram (t06_siege_ram_wall_of_text.png), Merge all (t31_merge_all_wall_of_text.png), Recruit Knights (t33_recruit_tooltip_essay.png): each fills half the screen with rules text about Warbands and Blood Levy. I had no idea if that text applied to me.
  - One tooltip says "in this milestone" (t13_tooltip_milestone_jargon.png). That sounds like developer wording.
  - The answer I wanted ("will this army fight? who wins?") was always somewhere in the middle.
- **Recruits don't go where I expected.** I thought recruits would join the army at my capital. "In a game with rulers, recruits never join the ruler's army", so they form a new army every time, and I had a pile of small armies at Crownkeep to merge or march each turn.
- **Magic.** Spells like Bloodrot and Far Sight fell on my provinces every few turns, but I never worked out how to answer them. My own mages (5) did… something. I never cast a ritual myself because I didn't know what it would do for me.

## 4. Dull or annoying

- **Recruiting 6 Knights takes 6 clicks plus checks.** Each click adds one unit, the list moves, and the tray grows. I want a number box or a "+5" button.
- **Every march is 5 actions:** select the army, click March, hover the target, click it, then Escape and re-open. Right-click to march from a selected army would halve it.
- **The chronicle pops open every turn** and covers the right third of the map. I had to close it before every turn.
- **The camera resets on the new turn** (zoomed in on my capital). I zoomed out the same way every turn.
- **End-of-turn playback is long.** With 30+ turns, I pressed Space every time.
- **Small armies spawned at the capital every turn** needed a separate march order each. There's no rally point.

## 5. Liked

- **The forecasts exist at all.** Hovering a target province and seeing "besiege / storm now: likely win (24 of 24 test battles)" is great once you understand siege vs storm.
- **The battle report** has a "Why" section and lists losses per side. It's the best thing for learning.
- **The chronicle with Watch / Battle report / Details** buttons, and the order tray with numbered tokens and a gold-left counter.
- **The map art** is readable: province colours, labels, army size badges, the citadel wall bar.
- **The ending was satisfying.** Starving Fangridge's walls to 1/9, the garrison sallying and losing (t34_won_at_fangridge.png), then a "likely win" storm and the win screen (t34_game_over_storm.png, t34_results_win.png).
- It never crashed, froze or printed an error in 34 turns.

## 6. Top 5 changes for a first evening

1. **Make siege vs storm obvious.** The first time a march targets a walled province, show a short popup or banner: "Marching here starts a siege. To attack the walls this turn, tick Storm on the army card." Put the Storm toggle right in the march forecast box.
2. **Stop controls from moving under the mouse.** Keep the recruit list in a fixed place (put status lines below it), and keep Close and End turn buttons in fixed positions. Add a quantity control to recruiting.
3. **Warn before losses, not after.** The forecast should count queued merges and moves. It should say plainly that a lost field battle can wipe the whole army, and show the garrison size before you march. Flag a sally risk when you park next to a fortress.
4. **Alert me loudly when I lose a province** or when research picks are waiting. Use a banner or a red badge that stays until I look, not a chronicle line I'll dismiss.
5. **Shorten tooltips to the answer first.** Give one line on what happens to me, and put the rest behind "More" or F1. Remove developer words like "milestone" and rules for other factions' mechanics.
