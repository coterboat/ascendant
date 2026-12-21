# Round 16 newcomer report (first-time player, Normal AI, default settings)

## 1. How far I got
- Played 18 turns (about 2 hours wall clock here). LOST on turn 18: the Thornmane Clans (computer) took my capital Crownkeep. Game-over screen: t18_gameover.png; final report t18_final_report.png.
- Per turn: 3-6 minutes, mostly waiting after clicks (1-3 s promised, often 10-15 s needed) and turn playback (25-40 s). Clicks pile up if you do not wait.
- Arc: T1-5 recruit and grab neutral provinces; T6 attacked Thornvale with 10 fighters and lost everything (t07_lost_battle.png); T9 swore the Oath of the Dawn; T16 became the Celestial Host; T17-18 the Clans arrived with ~57-60 fighters and besieged then stormed the capital.

## 2. Broke
- `errors` showed only 3 lines the whole game: "Screen space AA is currently unavailable on the Compatibility renderer" (x3), "Required extension VK_KHR_surface not found", "Condition err != OK". No crash, no freeze.
- Tooltips overlap/cut off the UI: on T7 hovering my capital put a large tooltip over the top buttons and over the map, with text from the tooltip colliding with the toolbar ("Lenses", "Codex", "?" drawn on top of the tooltip text, t07_tooltip_overlap.png). Many hover tooltips are huge (half the screen) and cover what I was pointing at.
- Order chips in the bottom tray: after I changed a sally plan the old orders stayed as ghost circles "1 2 3" and new ones were numbered 5-7 (t18_relief.png). Confusing, not wrong.
- Panel scrolling: the Fort panel is a very long scroll inside a small box; mouse wheel moved it unpredictably (I overshot several times) and the Sally checkboxes were far from the odds text.
- Several of my clicks on armies/province tokens did nothing the first time (the game was just slow), so I could not tell lag from a missed click.

## 3. Confused me
- Start: the New Game screen and "builds" screen came with defaults, fine. But on the map I did not know what to do first. The bottom-left hint "March: click an army, then March on its card. Recruit: click your capital, then Recruit." answered it within a minute. Good, but it is tiny.
- Recruit: I clicked the "Recruit Spearmen" row; nothing seemed to happen (it was just slow); the "+5" and "Max 4" buttons next to each unit were unclear: +5 recruits five? Max fills the limit? I guessed. Tooltip did not appear quickly.
- "Research went on by itself" popup (T4): I had not understood Research at all. It told me clearly, but I had ignored the top-left Research chip for 3 turns. I want the first turn to tell me to pick research.
- Why did my 10 fighters die at Thornvale on T6 (t06_forecast_10v4.png, t07_lost_battle.png)? Before marching, the card said "if no one else comes: likely win 24/24; if the Clans' ~4 come too: likely loss 0/24". I took the 24/24 line as the real answer and ignored the second line: the game DID warn me, but the order of the lines and the same green/red framing made me gloss over it. Then I lost every unit to a third side (Clans) I could not see. The enemy being able to arrive at the same time as me is not the normal expectation from Civ/AoW; the report explained it ("Thornmane Clans (4 fighters) against Free Holds against you") but only after.
- Battle viewer (t07_battle_morale3.png): "morale 3" for me vs 13 for the Clans, "breaks at 43 hp"; I did not know what morale 3 meant or why mine was so low (maybe having a ruler-less army). The "Why did that happen" panel was empty until I pressed play.
- Gold: income "+31 per turn" but gold seldom rose that much because of recruits; the Chronicle bottom line "Gold 36, recruits cost 32, leaving 4. Income +31 if no provinces change hands" explained it very well.
- Armies "merge": I ordered a merge and the card said "The Crown's 4th can't march on its own this turn; march the Crown's 3rd" which I had to parse. Worked, but wordy.
- Magic (t13_magic.png): "Magic: 1 spell your ruler casts" - I did not understand how spells are used; there is no cast button. It turned out spells are cast automatically in battle. I only learned this from the Magic tab's "Battle spellbook" text.
- The T17 war-horn and T18 besieged messages (t17_war_horn.png, t18_besieged.png): excellent forecast of danger (60 vs 33), but by then I had no way to fix it: I had no gold (0, cut off, recruits blocked). I did not understand that gold would hit 0 because I recruited every turn; nothing warned me earlier that the Clans were massing (~25 on T12, ~40 on T15 as "≈" plates). I read those plates as small markers.
- Fort panel (T18): "Hold" shows close 10/24, "Sally" likely loss 0/24, "Sally+relief from Westwatch" likely win 19/24. I did the relief+sally, the forecast said win, and I lost anyway (t18_final_report.png: 58 vs 38). The forecast on the card was for 19 of 24 simulated wins; the actual result was a loss and the final report did not tell me what went differently (Briarwardens from Highcrag also arrived; the card had said "Relief from Westwatch, with that sally" but the hover said close 13/24 for relief alone). I could not tell which number to trust.
- "Danger" red card on my army at Highcrag (T7): good, but I did not realise I could not fix it except by retreating.

## 4. Dull or annoying
- Waiting: every click needs 10+ seconds here; a turn is dozens of clicks. Turn playback runs 25-40 s and I skipped it (the "Skip playbacks?" popup on T9 was fine).
- Recruiting: every turn I re-clicked capital -> Recruit -> units; no "repeat last turn's recruits" or default queue. By turn 10 this was most of my clicks.
- Merging armies after every recruit round was tedious; recruits appear as a new army each turn at the capital rather than joining the one standing there.
- Moving the same stack back and forth between Crownkeep/Highcrag to dodge danger.
- Long tooltips: each hover is a wall of text. Useful once, noisy after.
- I never found a way to zoom out to see the whole island and enemies without scrolling the wheel; the map shows only a corner of the land at start and my pieces are small on it.

## 5. Liked
- Order forecasts on the march card ("likely win 24/24", reasons, what happens next turn, "the Clans' ~4 come too") are the best thing in the game; I always knew what an order does before committing.
- The Chronicle/plan list: "Gold 35, recruits cost 32, leaving 3. Income +31 next turn. That includes Heavy Tithes +6..." answered my gold questions on the spot.
- Oath preview screen (t09_oath_preview.png): "You gain / You lose access to", unit before-after table with portraits. Brilliant and exactly like a good 4X.
- Battles are watchable, with Why panel, timeline, speed buttons and Skip.
- Rulers screen (t08_rulers.png): clear, with fog-of-war explained.
- Art and names; the map with bright province colours is readable.
- Autosave each turn; menu is simple.
- Bottom-left plain-language hint line and the "Research went on by itself" popups that explain what happened.

## 6. Top 5
1. Make the opponent's incoming force visible before it's too late. On T12-T16 I saw only "≈25", "≈40" plates; there was no warning like "the Clans can reach your capital in 2 turns with ~60". The only alert came on the very turn they were at the gates. Add a clear threat banner/timeline at T-3.
2. Make "someone else may arrive too" the headline of the march forecast, not a second line (and show worst case in red first). My T6 loss of the whole army was a forecast I misread.
3. Speed/lag: reduce clicks and waits. Remember last recruit order (one-click "same as last turn"), auto-merge new recruits into the capital army, and give instant feedback on click (pressed state) so I don't double-click during slow frames.
4. Explain the economy/defence trade earlier: a first-evening nudge "you are spending everything; if enemies arrive you can't recruit" and a view of enemy income/strength vs mine so I can tell I am losing before turn 17.
5. Fix the presentation of long text: tooltips overlapping the top bar (t07_tooltip_overlap.png), the huge scroll in the fort panel with the Sally checkboxes separate from their odds, and add an upfront first-turn guide to Research and Magic (spells are auto-cast; say so).
