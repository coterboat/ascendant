# Newcomer round 13 (12-11): the Crown in a game of three on Noonfork

A fresh AI player who never saw the code played the build at ee6631f (after tickets 15, 14, 12 and 11) in a frozen worktree, through tools/qa/play/play.sh only. Shots in round13-shots/ (JPEGs; the report names them .png).


Setup: Noonfork, three players (available without ticking anything), Aurel Crown (Sun and Law) vs Thornmane Clans and Candlewake, both Computer (Normal). Everything else default.

## 1. How far I got
- 30 turns. **I won on turn 30.** Candlewake were knocked out on turn 23 by the Clans (who took the Long Vigil). I took Fangridge on turn 30: 42 vs 33, their ruler died (t30_victory.png, t30_final_report.png).
- No crashes, no freezes. `play.sh errors` was empty every check (turns 10, 14, 22, 27, end).
- About 60 min total, about 2 min per turn (30-60 s of orders + 25-40 s of resolution and playback).

## 2. Broke
- Hover preview / tooltip / order pointing at different provinces: t5 Gloamwood (t05_hover_mismatch.png), t14 Goldmead (t14_hover_mismatch2.png), t25 tooltip said "Ravenhold" while the card said "Grimtor: can't be ordered" (t25_preview_vs_tooltip_mismatch.png). I had to wiggle the mouse a few pixels and re-hover.
- Clicks landing on the wrong province: t6 clicked the Goldmead label and got another card (t06_click_wrong_province.png); t14 clicked Crownkeep and got Goldmead (t14_click_crownkeep_gets_goldmead.png); t27 ordered the 8-knight army to Ravenhold and the order bar said "→ Grimtor" (t27_grimtor_not_ravenhold.png).
- Stale forecast after switching armies (t06_stale_forecast.png).
- Merge dropped: t15 I clicked "Merge all into the Crown's 6th", then March. The bar changed "1 Merge" to "1 → Goldmead" and the 6th marched alone, leaving the 3rd's 22 behind (t15_merge_dropped.png).
- Drawn wrong: preview army out at sea (t11_ghost_in_sea.png); plates far from their province or jumping between shots (t11_plate_moved.png, t13_plates_misplaced.png); the enemy ≈25 plate drawn over my capital (t15_enemy_plate_over_my_capital.png); a badge tooltip opening far from the badge (t05_badge_far.png).
- Stray numbered bubbles ("1 (+3)", "8 11") all over the map after resolution, and I never learned what they mean (t04_bubbles.png, t10_stray_bubbles.png).
- The recruit list shifts when new keep rows appear at its top. I clicked "Max knights" and got ×8 Crossbowmen (t26_recruit_list_shifted.png).
- The camera jumped after I closed popups, so my click hit Ashgate province instead of my army (t29_camera_jump_wrong_select.png).
- Truncated forecast lines ("fight the Th…", "likely loss 0/…") (t27_fangridge_risky_forecast.png). "▾ More" overlaps card text.

## 3. Confused me
- End turn needs two clicks (plan review, then Seal), and the button doesn't say so (t01_plan.png).
- I didn't know other keeps can recruit until turn 29: you click the keep row at the top of the recruit panel (t29_other_keeps_recruit.png). I wasted roughly 6 turns of recruits.
- Picking an army out of a "+2" stack needs an expand click first. Clicking the visible plate often grabbed the ruler instead.
- "Merge all" greyed out because the ruler stays apart. The hover tooltip answered it in about 10 s (t03_merge_ruler.png).
- t15/16: I lost Highgate, Hollowcross and a forgotten 3-man army. The report explained what happened, but nothing warned me beforehand.
- t27: the warning that the Clans' ~30 might come was truncated. I went anyway and lost 9 of 16 (t28_lost_at_fangridge.png).
- The Wake / Deep Wake / "the dead rise here" was never clear to me.
- "Research: nothing left" by turn 27 surprised me. The Oath preview did warn that Bastion closes (t08_oath_preview.png).
- Tooltips answered almost every question in one hover. I never needed the codex.

## 4. Dull or annoying
- 10-15 routine clicks every turn: march, Esc, capital, Recruit, scroll, Max, End, Seal. The recruit panel needs scrolling every turn.
- Most turns opened a popup plus the Chronicle over the map (t13_warhorn_clutter.png). The camera sometimes zoomed into the capital after the turn.
- 25-40 s of playback per turn.

## 5. Liked
- The forecasts ("likely win 24/24 · ~1 of 42 falls · win: +9 gold a turn"), including two armies counted together (t18_joint_forecast.png).
- The capital danger warning and "garrison fights with you" (t17_capital_danger.png, t17_garrison_fights_with_you.png).
- The siege card's storm-or-wait choice with odds (t21_siege_card.png).
- The Standings tooltip and the "A rival is out" popup (t24_standings.png, t24_rival_out.png).
- The battle replay and Skip to end (t02_battle.png). The research preview. The end-screen story.

## 6. With three players
- Who was winning: yes, via Standings (provinces, land, fighters) (t12_standings.png, t24_standings.png).
- Did the other two fight each other: yes. Standings said "Clans took 4 from Candlewake, Candlewake took 3 from Clans", and the Chronicle reported it as "Seen abroad". Clans eliminated Candlewake on turn 23.
- How to win: only found in the Standings tooltip around turn 12 ("last faction standing; out when another holds your capital at end of turn"). Not shown at the start.
- Garrison with an army sent home: the march preview on turn 17 said "garrison fights with you"; the turn 9 report said the garrison joined a fight (t09_garrison_joined.png). Crownkeep was never actually attacked.
- Capital falling without a fight: no. Fangridge fell in a real battle after their army moved in. The forecast had said "besiege, no fight at walls", so the battle was a mild surprise.

## 7. Top 5
1. Make hover and click target exactly the province under the cursor, so preview, tooltip and order agree.
2. Never let a later order silently replace an earlier one (the turn 15 merge followed by a march).
3. Show the win condition and "your keeps can recruit" from turn 1; give keeps their own recruit button and keep recruit buttons in fixed positions.
4. Never truncate the forecast's risk line.
5. Cut the clutter and repetition: anchor or remove the stray bubbles, draw plates on their own province, merge the start-of-turn popup with the Chronicle, add "recruit again".
