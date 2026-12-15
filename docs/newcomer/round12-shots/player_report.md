# Ascendant: first evening playtest (session r12)

Setup: New game, ticked "Candlewake (preview)", map Noonfork (3 seats). I played the Aurel Crown against the Thornmane Clans and the Candlewake, both Computer (Normal). Everything else left at its default, including the build screen (I kept "Regent's Court").

## 1. How far I got

- **I won on turn 23.** I took the Thornmane capital Fangridge at the end of turn 17, which put them out. I took the Candlewake capital, the Long Vigil, at the end of turn 23. That gave the "Aurel Crown wins" screen (`131600_t24.png`, `131608_end2.png`).
- Real time was 12:31 to 13:16 UTC, about 45 minutes for 23 turns.
- A turn took me roughly 1.5 to 3 minutes: about 30 s waiting after End turn, plus my planning. The early turns, where I was reading everything, took longer.
- **No crashes and no freezes.** `play.sh errors` printed nothing every time I checked, including at the end.

## 2. Broke

1. **The Plan panel lost its footer (turn 2).** After I pressed End turn, the Chronicle "Plan" panel opened without the "Seal the orders" footer (`123654_t3.png`, `123702_seal2.png`).
   - I clicked the "Seal in the Plan" button in the top tray, and nothing happened.
   - I closed the panel and pressed End turn again. Then the footer appeared and sealing worked.
   - Before this I had watched my first battle from the "Your first battle" prompt and closed the battle viewer.
2. **Stray markers over enemy fog (turn 3).** The plan view showed floating numbered markers ("1 6", "2 7", "4 5") over fogged enemy land (`123925_plan3.png`). I couldn't tell what they referred to.
3. **The recruit list shifted under my mouse (turn 8, `124944_rc8.png`).**
   - Once I owned a second fort (Highgate keep), a new fort line appeared at the top of the recruit card. That pushed all the unit rows down.
   - My click, aimed at "Max" for Knights, bought Crossbowmen instead.
   - Later in the game the rows moved again whenever another fort line appeared ("Fangridge (citadel)", "Bramblewood (keep) from turn 23").
4. **A recruit click looked like it did nothing (turn 23).** I clicked "Max 8" for Knights once. The next shot still showed 2 orders and an unchanged list (`131516_rc23.png`). A second click showed 8 Knights ordered (`131523_rc23b.png`). I got 8, not 16, so probably only the redraw was slow, but at the time it looked like a dead click.
5. **The camera zoomed far out after some turns.** After turns 2 and 22 the map came back zoomed all the way out, and I had to scroll-zoom back in each time.
6. **Clicking my capital selected the army there instead of the province (turn 9, `125218_rc9.png`, `125231_rc9b.png`).**
   - The bottom-left hint says "Recruit: click your capital, then Recruit". When an army stood in Crownkeep, clicking it opened the army card instead.
   - The army card does have a Recruit button, so I found a way round it.
   - Clicking the empty part of the province gave the province card.
7. **The army-chip column re-ordered itself when I clicked (turn 3).** I clicked the "5" chip and got the ruler.
8. **The "Storm now" checkbox moved around.** It sits beside March on one card (`130530_k17c.png`) and wraps under Recruit on another (`131219_ag21b.png`). It also only shows up after you give a march or siege order. The first time, I nearly missed that storming was an option at all.

## 3. Confused me

- **Colours on the new-game screen (`123210_noonfork.png`).** My seat swatch said red "Vermilion", but the Aurel Crown banner is blue. The Thornmane banner is red, but they play as "Cobalt" blue. For the whole game I had to remember that the blue banner is the red player.
- **No seat-count control.** I was told to pick 3 seats, but there was no seats control. Picking Noonfork set it, and "Swap seats" changed to "Rotate seats".
- **The build screen (`123225_builds.png`).** I took the default "Regent's Court" without knowing what I was choosing.
  - The end screen told me I had "mandates: Heavy Tithes and King's Roads" and "4 kept power".
  - In 23 turns I never saw mandates in play and never knew what they did.
  - The top bar shows "the Ever-Regent · 4 kept" all game. I never found out what "kept" means.
- **Merge rules (`123549_merge.png`).** "Merge all" was greyed out on turn 2 because the ruler doesn't count as an army to merge with. The hover told me so, but I expected the ruler to just join.
- **Research keeps going idle.** It stopped and said "pick one" on turns 8, 13 and 16, and showed "nothing left" from turn 22.
  - Each time I lost a turn of research or nearly did.
  - The Celestial Host line popup on turn 13 (`125728_t13.png`) was useful, but having to come back to Magic separately once the path was complete (`125740_res13.png`) surprised me.
- **Battle Spellbook.** I never knew whether my spells actually did anything. The battles I watched didn't make it obvious.
- **"No enemy army there now; enemies may still move in" (`130022_o14.png`).** I read the forecasts as safe and moved a 22-strong army to Hollowcross on turn 18. The Candlewake's 42 walked in and wiped it out (`130829_t19.png`, `131007_br20.png`).
  - The battle report's "Why" panel explained it very well afterwards: flame +2 attack and the bigger force.
  - But the march preview did not warn me that a ~40 army was one step away. The Grimtor preview *does* say "rivals' ~64 in 4 armies next door, if they come: likely loss" (`125617_g12.png`). The Hollowcross order didn't, or I didn't see it.
- **No retreats.** "The side that loses a battle loses every army it had there: there are no retreats" (`131007_br20.png`). That's harsh and I only learned it by losing 22 fighters. It deserves a line before you march.
- **Candlewake mechanics.** The Wake / flame / harbour / "the dead rise here" text on province tooltips (`131441_lv23b.png`) was long. I still couldn't tell you what a Deep Wake does to me, as opposed to them.
- **Tooltips are huge.** Hovering a province gives a paragraph about wash colours and emblems every time (`125617_g12.png`). I wanted the income and owner at a glance, with the rest behind F1.

## 4. Dull or annoying

- Every turn I had to close several popups: the Chronicle, a "Province lost" box and the province card. Then I had to re-zoom the camera.
- The Esc key closes the whole army card, not just march mode, so I kept losing my place.
- Recruiting is many clicks: capital, Recruit, scroll, Max, and every turn. A "repeat last recruit" option would help.
- The end of the turn has two steps, End turn then Seal, and the first one opens a big panel every time.

## 5. Liked

- **Battle forecasts.** "Won 24 of 24 test battles", with expected losses, before every march and storm (`130530_k17c.png`, `131441_lv23b.png`). This is the best thing in the game. I always knew the odds.
- **The "Why" panel in battle reports** (`123502_battle3.png`, `131007_br20.png`). It tells you exactly why you lost, in plain language.
- **Sieges.** The full arithmetic is spelled out: walls drop by 3 a turn, reach 0 in N turns, storm now meets +4 defence. Combining a siege with fresh troops and "Storm now" felt clever and was clearly explained.
- **The Oath screen.** The preview when swearing the Oath of the Dawn (`124825_swear.png`) and the research tree with "What it brings" (`125740_res13.png`).
- **Standings tooltip** (`124850_stand.png`, `130700_stand18.png`). It tells you how to win, that there is no diplomacy, and who has the most land.
- **"You put a rival out"** (`130648_t18.png`) and the end screen's "The fog lifts" summary (`131608_end2.png`).
- The map looks lovely, and the Chronicle's sort and filter chips are nice.

## 6. Top 5 changes

1. **Make the march preview warn about big enemy armies next to the destination**, the way the Grimtor preview did. Also say "losing means the whole army dies, no retreat" before the march. That would have saved my 22-man army.
2. **Stop the recruit list shifting under the mouse.** Put the fort lines below the units or in a dropdown, and give a clear sign that a click registered.
3. **Explain or surface mandates and "kept power" during play.** Right now I chose them blindly at setup and only learned their names on the victory screen.
4. **Cut the per-turn upkeep.** Keep the camera zoom between turns, make Esc back out one step instead of closing the card, and keep research from going idle (auto-pick, or a loud warning on End turn).
5. **Shorter tooltips.** Owner, income and garrison first, and the colour-and-emblem lore behind F1. Also make the seat colours on the new-game screen match the banners.

## 7. Closing questions

**(a) Who were my opponents, and what did I learn about them?**
- **The Thornmane Clans** (blue square emblem, red banner) were east of me.
  - They had ~10 to 30 men spread over several armies, plus a citadel capital at Fangridge.
  - They also fought the Candlewake, who took Redfallow from them on turn 9.
  - They were weak and passive towards me. My knights took their land and their capital fell on turn 17.
  - The end screen says they became "the Thorn Wild", which I never saw in play.
- **The Candlewake** (gold triangle) were in the south and west.
  - They kept one big doom-stack of ~40 fighters with their ruler.
  - It used "flame" for +2 attack, and its Combwardens had extra HP.
  - It moved fast and took my lightly held provinces: Threeways, Hollowcross, Highgate, Ravenhold, Oakenshaw.
  - Their capital stayed weakly held (~16), so I won by going round their army to their capital.
  - I learned about their flame and harbour mechanic from the first-contact popup on turn 5, but never really understood it.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
- **Who was winning:** yes, roughly. The Standings tooltip gave provinces, land income and fighters seen.
- **Who was next door:** yes, from the map colours and the march previews.
- **Ganging up:** I could see the two AIs fighting each other early (Redfallow), so I knew they weren't allied. The game also says there is no diplomacy. But I couldn't tell whether both were targeting me at any given moment.

**(c) What did I never understand?**
- Mandates, and "kept power" / "4 kept" in the top bar.
- What my battle spells did in a fight.
- What the Candlewake's Wake states (Sitting Up / Wake-Line / Deep Wake) do to me in practice.
- What the floating numbered markers over the fog in the plan view were.
