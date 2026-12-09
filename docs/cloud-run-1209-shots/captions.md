# Pictures for the 12-09 morning report

Real game window, 1600x900 (scaled to 1280). "Before" shots are newcomer round 1 on `next` as it was (663a06d); "after" shots are this
branch, `claude/ascendant-48h-1209`. Draft; refreshed with round 2's fixes before 14:00Z.

| picture | what it shows | commit |
| --- | --- | --- |
| 01a_before_recruit_list_moves.jpg | Before: after one recruit, a "Recruit ordered" line pushed the list down, so the next click on the same spot bought the unit above. | (next 663a06d) |
| 01b_after_recruit_list_stays.jpg | After: the line has its own fixed slot; two clicks on Recruit Tuskers buy two Tuskers. | 7a2b5ab |
| 02a_before_siege_forecast.jpg | Before: marching on walls said "besiege the citadel · storm now: likely loss": it read as a battle you'd fight. | (next 663a06d) |
| 02b_after_siege_forecast.jpg | After: "besiege, no battle this turn · garrison ≈74 vs your 62 · tick Storm now to fight: likely loss". | d35ff7a, 903b00f |
| 03a_before_loss_unexplained.jpg | Before: "the enemy broke and fled": nothing says the Crown's whole army (13 fighters) was destroyed with it. | (next 663a06d) |
| 03b_after_loss_said_plainly.jpg | After: a red line says how many fell, that the rest fled and were cut down, and that there are no retreats. | fc165eb, 63e7041 |
| 04a_before_province_lost_silently.jpg | Before: Stonegate was lost on turn 20; only its colour changed (top left: "Research: choose · 16 waiting"). | (next 663a06d) |
| 04b_after_province_lost_notice.jpg | After: a "Province lost" notice waits until you've seen it, and heads the turn report. | 1e7a107 |
| 05_best_oath_preview.jpg | The game at its best: the Oath of Blood's preview, gains, losses, every unit before → after, and how they'll look. | 8c94820 (round 2's build) |
| 06_best_siege_lifted.jpg | The game at its best: the round-2 player lifts the siege of their capital; the Chronicle tells the turn. | 8c94820 (round 2's build) |
