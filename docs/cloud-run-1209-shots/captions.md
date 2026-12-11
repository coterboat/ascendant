# Pictures for the 12-09 morning report

The real game window (scaled to 1280 wide). "Before" shots are what three first-time players (AI testers that never saw the code)
met; "after" shots are this branch, `claude/ascendant-48h-1209`, with the fix. Refreshed 13:50Z.

| picture | what it shows | commit |
| --- | --- | --- |
| 01a_before_battle_panel_said_0_hits.jpg | Before (round 4): watching the storm of Crownkeep, the "Why did that happen" panel read "0 of 0 hits" and "0 of 55 have landed" while both bars had fallen. | round 3's fixes merged |
| 01b_after_battle_panel_matches_the_bars.jpg | After, the same battle and moment: "Round 4 begins: 55 attacks to come", "Battle so far: 438 of 710 hp · 214 of 439 hp" (as the bars), and round 3's real totals labelled as round 3. | 5d227a1 |
| 02a_before_siege_forecast.jpg | Before (round 1): marching on walls said "besiege the citadel · storm now: likely loss", which read as a battle you'd fight. | `next` 663a06d |
| 02b_after_siege_forecast.jpg | After: "besiege, no battle this turn · garrison ≈74 vs your 62 · tick Storm now to fight: likely loss". | d35ff7a, 903b00f |
| 03a_before_space_started_a_rematch.jpg | Before (round 2): Space, pressed to skip the last turn's replay, went on to start a rematch: the player never saw that they had lost. | round 1's fixes merged |
| 03b_after_results_wait_for_a_click.jpg | After: the results wait for a click (no button lit, keys held back for a moment, "Tab picks a button, then Enter"). | c5293c1 |
| 04a_before_no_battle_promised.jpg | Before (round 3): "Blackwood: besiege, no battle this turn"; the army inside marched out, met the player on the border, and the player lost two armies and the king. | round 2's fixes merged |
| 04b_after_border_battle_warned.jpg | After (staged on round 3's position, flat map): "if the army inside marches out at you: border battle: likely loss · won 0 of 24". | 2a70dcd |
| 05_best_oath_preview.jpg | The game at its best: the Oath of Blood's preview, what you gain and lose, every unit before → after, and how they'll look. | round 2's build |
| 06a_before_undefended_beside_a_stack.jpg | Before (round 6, turn 29): "Redfallow: undefended, capture it", with the Clans' ruler and six armies next door. The player's 56 fighters died that turn. | ecad0dd |
| 06b_after_forecast_names_rivals_next_door.jpg | After (staged, Noonfork): "Hollowcross: empty now, but not safe · the Clans' army (~30) + 1 more next door · if they come: likely loss · won 0 of 24". | c7a1f72 |
| 07a_before_no_standings.jpg | Before (round 6, the same moment): in a game of three the top bar only names each rival and "in sight now"; no land, income or strength, nothing on whether the rivals fight each other. | ecad0dd |
| 07b_after_three_way_standings.jpg | After (staged, Noonfork): the Standings hover, as far as you know: each faction's provinces, land income and fighters, who holds the most land, the rivals' last fight, how a game of three is won. | 8d09f99 |
| 08_plan_first_open_turn2_seal_shown.jpg | Seen in a real window (play script, 1600x900, Quick start, head 2e4b434): End turn on turn 2 opens the Plan with its gold line and "Seal the orders · End turn" (rounds 10 and 12 had it open without them). Turn 1 the same. | f48e15b, 04dbba3 |
| 09_relief_fights_with_garrison.jpg | Ticket 15 (staged, flat map, real window via xvfb at 1600x900): the Crown's 2nd marching into its own Stonegate (a keep held by 12) with the Clans' 15 next door: "Stonegate: garrison fights with you · if the Clans' army (~15) comes: · likely win 24/24 · ~8 of 20 fighters fall" (the garrison counted, with its cover). | 32ed9d9 |
| 16_2a_before_keep_rows_push_recruit_rows.jpg | Ticket 16 item 2, before (f7b7dff, real window via xvfb at 1600x900, round 13's own game loaded at the start of turns 25 and 26): Crownkeep's Recruit section. Two keeps taken during turn 25 add two rows to the fort picker above the recruit rows, so on turn 26 every row sits two rows lower: the player's usual "Max" spot (after the same scroll) now held Crossbowmen, not Knights. | f7b7dff |
| 16_2b_after_recruit_rows_stay.jpg | Ticket 16 item 2, after (same saves, same window): above the rows is only "Recruit at Crownkeep" and its count on one line, whatever forts you own; the rows are at the same height on turns 25 and 26. The picker of your forts ("Recruit at another fort: click it") is under the rows. | this branch, item 2 |
