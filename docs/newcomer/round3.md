# Newcomer round 3: a first evening on a small screen (12-09)

A new fresh player (an agent that never read the source), the Crown against the Clans (Computer, Normal), defaults, in a **1280x720**
window, on the build with rounds 1 and 2's six lanes merged. Played through `tools/qa/play/` (session n3); shots in the run's scratchpad
(`newcomer3/`). The agent's report, condensed by the director; findings and the agent's words kept.

## 1. How far I got
- Aurel Crown, the "Warrior King" preset plus Drilled Ranks, against the Clans. **Won on turn 16** by taking Fangridge; 17 battles; 7
  provinces each at the end. Lost the ruler once (King Corvane I); a successor came 2 turns later.
- About 30-40 s of resolving a turn, then a replay skipped with Space; 1.5-3 minutes a turn with orders.
- `play.sh errors` empty at turn 13 and at the end. No crash, no freeze.
- Did: recruited a lot (spearmen, crossbows, knights, adepts, a siege ram, sunspears); Merge all; split by dragging onto New army;
  researched Sunlance, Shield of Law, Sunburst; swore an Oath (Celestial Host); **watched a battle in full**; besieged Fangridge and
  ordered a storm of Blackwood from the march; **saved and loaded** from the Menu (about 30 s, worked); used Esc to cancel a march.
- Not done: cast a spell by hand (battle spells cast themselves; nothing in "Cast a ritual" was affordable or useful); storm walls.

## 2. Broke
- **A click on an army plate selects the province instead** (turns 3, 4, 6, 13): a second click on the same plate, or a click where
  two armies share a province, opens the Province card; once a click meant for an army went to the next province.
- **Clicking Recruit with an army selected started a March** (turn 16): Recruit and March sit in the same spot on the two cards.
- **The march preview said "no battle" and a battle came** (t13_forecast_no_battle.png, t14_border_battle_ruler_lost.png): marching on
  Blackwood read "besiege, no battle this turn"; the enemy army marching out of Blackwood met mine on the border (both swapping) and
  I lost two armies and my ruler. The army card warned in red about Blackwood; the one-line preview didn't.
- **The research screen contradicts the top bar** (t14_research_contradiction.png): "Nothing is being researched" while the bar reads
  "Research: Sanctum Ward 11/15 · auto" and the card says "done at the end of this turn".
- **The tray cuts words off** at 1280x720: "Storm Blackwo…", "2 Sunstone Adep…" (t10_order_tray_truncated.png, t13_storm_from_march.png).
- **"Storm the walls" on a besieging army did nothing visible**: it showed the siege panel and I found no confirm.
- **The "Province lost" popup and the Chronicle cover the map after every turn**; the popup's OK is in a different place each time.

## 3. Confused me
- **The victory felt unearned**: "Fangridge: take the empty citadel" (t16_take_empty_citadel.png); the computer left its capital empty
  while its 25-strong army stood beside it.
- **Siege vs storm**: "Storm now" on the march card is clear; "Storm the walls" on a besieger isn't; "storm called off: nobody was left
  inside the walls" surprised me.
- **The ruler travels alone** and greys out Merge all (t10_merge_ruler_greyed.png): I expected to attach the king to an army as in
  AoW4. The tooltip explains, after I tried.
- **"won 0 of 6 test battles" vs "24" elsewhere**, against a range "about 25 (23-27)": unsure how far to trust it.
- **Spearmen became Sunspears** after the Oath, and the recruit list changed with no notice I saw.
- The Oath preview (t09_oath_preview.png) was good, but what I gave up ("Closed for the rest of the game") wasn't plain.

## 4. Dull or annoying
- After every turn: dismiss the popup, close the Chronicle, zoom back out, re-find my armies: 4-5 clicks before I can play.
- End turn is two clicks (End turn, then Seal orders).
- Recruiting means going back to the capital every turn. The replay zooms the camera in and leaves it there.
- On 720p the danger line is often below "More".

## 5. Looks
- The map is lovely; portraits nice; the battle view readable, with hp bars and a speed control.
- Plates pile on each other where armies stack (Fangridge, turn 13). The notification icons on the left are unlabelled.

## 6. Liked
- The forecasts on hover during a march; the recruit "Max" hover's gold math; the battle report's Why; numbered order badges and
  the tray; quick save and load; a 16-turn first game.

## 7. Top 5
1. The march preview must agree with the danger warning: if an enemy can meet you on the border, it must not say "no battle".
2. A click on an army plate always selects that army (cycle stacked armies separately); Recruit and March not in the same spot.
3. After a turn, put the camera and the UI back as I left them; one key dismisses the popup and the Chronicle together.
4. Make storming obvious: one "Storm now" with odds on any army next to or besieging walls.
5. Make the computer defend its capital, so a win feels earned; fix "Nothing is being researched" beside an auto research.
