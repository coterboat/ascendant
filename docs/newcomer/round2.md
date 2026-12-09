# Newcomer round 2: first evening as the Thornmane Clans (12-09)

A new fresh player (an agent that never read the source), the Clans against the Crown (Computer, Normal), default settings, on the
build with round 1's three fix lanes merged. Played through `tools/qa/play/` (session n2); shots in the run's scratchpad
(`newcomer2/`), named below. The agent's own report, as it gave it (it couldn't write the file itself).

## 1. How far I got
- Played the Clans as Player 1 ("Swap seats" put them in my seat, easy to find), default ruler build (the Great Thornmane).
- **Lost on turn 19**: the Crown took Fangridge (t19_results.png). 12 provinces to my 2, 17 battles.
- Resolving took about 15-25 s a turn, plus about 8 s of replay and popups; planning 1-3 minutes.
- Did: recruited several of one unit in a turn (easy: click the same row again); took the neutral fort at Ironspike, and took it back
  on turn 13; besieged walled Deepwood on turn 17 (a relief force wiped the besiegers next turn); defended my besieged capital on
  turn 15 (relief march plus a sally won); split by dragging a portrait out; merged with "Merge all" twice; researched spells and cast
  Call the Pack twice; swore the Oath of Blood; used Escape all the time; followed the Chronicle's "Needs you".

## 2. Broke
- **Space on the game-over screen started a rematch without telling me.** On turn 19 I pressed Space twice after sealing, as every
  turn, to skip the replay, and landed on "New game - Rematch" (t20_suddenly_rematch_screen.png). I never saw that I had lost.
- **The replay gives away the ending.** The HUD reads "Game over Turn 19" and Fangridge is already blue while the replay is still on
  "Movement" (t19_game_over_spoiled_in_replay.png). At 1x Movement sat on screen over 30 s.
- **After "Merge all" my next click went through to the map.** Merging closes the army card; my click where March had been hit the
  board, the camera jumped to far-away Westwatch and opened its card (t19_after_merge_click_fell_through.png).
- **The camera sometimes ends up off to the side** after clicking a province or army from a list or the Chronicle (t11_map_panned_away.png).
- **The order tray gets cut off** at 6-7 orders: a scrollbar, later orders hidden (t06_tray_clipped.png).
- **The recruit list moves between turns**: new rows and new costs after the Oath, so the same spots bought other units (t09_recruit_list_shifted.png).
- **The first frame of the map is black** for a few seconds (t01_black_map.png).
- **Cut-off text**: "Paths taken" on the results screen; army subtitles ("...and Thornmane Sha..."); a card's last line under "More".
- **Two odds readouts disagree**: the relief card said "likely loss", the tooltip on the same order "close (12 of 24 test battles)" (t15_odds_disagree.png). We won.
- **Labels move when the Chronicle opens**: the map shrinks and plates shift; the enemy Ruler seemed to be at Ebonpeak, but was at Bloodfen.

## 3. Confused me
- **Why I kept losing even-looking fights** (t08_wildmoor_lost.png, t09_army_lost_border.png, t09_battle_report.png), and
  "the Great Thornmane has fallen" (t10_ruler_fallen.png): I didn't know my ruler fights with the army, or what losing it costs.
- **My capital fell in one turn**: about 22 units plus my ruler in a 9/9 citadel, to "Iron Colossus" and "Iron Knights"
  (t19_final_report.png). I never saw those units coming; the plates said ≈20 and nothing warned their army outclassed mine.
- **The odds aren't clear**: "0% (likely loss) · 0% at range top", "likely loss", "12 of 24 test battles". I never understood "at range top".
- **Merge is an order, not instant**: the merged army couldn't march that turn, and nothing said so.
- **Split by drag** is explained only by a cut-off sentence on the card.
- **Research was on auto** for the first 10 turns and I didn't notice; I learned it from the results screen.
- **Fog plates**: "≈5 · 3 turns ago" took a while; the hover explains it but is long.
- **The siege warning was buried**: that the enemy at Greenglade could reach my besiegers was the 6th line behind "More"; ≈20 and
  their Ruler came and wiped all 8 (t18_siege_army_wiped.png).

## 4. Dull or annoying
- Recruiting: capital, Recruit, each row once per unit: 6-8 clicks every turn.
- The same pile every turn: the replay, "Province lost" toasts, the Chronicle over the right third, province cards.
- Important lines on long cards hide behind "More". Tooltips are walls of text (the Ironspike one filled half the screen with
  repeated "Glimpsed from..." sentences).

## 5. Looks and sound
- The painted map, the fort models and the portraits look good. Units on the map are small blobs, hard to tell apart.
- Battles were text only for me; I saw no fight. (Director's note: the 3D battle is behind each battle's Watch button; it wasn't found.)
- No sound at all. (Director's note: the harness runs with a silent audio driver, so this is the test rig, not the game.) A horn when
  my capital is besieged or falls would have saved me.

## 6. Liked
- The Oath preview: gain/lose lists, a before/after table, the new art (t13_oath_preview.png).
- The undoable order tray with gold left, and the Plan's forecast before sealing. The ritual window's price, wolves, duration, gold left.
- Lifting the siege of my capital on turn 15 (t16_siege_lifted.png). "What the computer was thinking". Sealing simultaneous orders.

## 7. Top 5
1. Space or Enter must never skip past "You lost" / "You won"; don't show "Game over" in the HUD before the replay reaches the capture.
2. Warn clearly about danger: a stronger enemy (by quality, not count) next to my capital; my ruler marching into a fight it can lose.
3. One odds format everywhere ("Win 50% (12/24)"), the card and the tooltip always agreeing, on the card's first lines.
4. No clicks falling through after Merge, Split or closing a card; a "centre on capital" key.
5. Recruiting as a quantity picker in a stable order; no tray clipping; tooltips of 2-3 lines with "F1 for more".
