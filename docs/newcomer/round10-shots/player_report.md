# Ascendant: first evening (run r10)
Setup: Noonfork, 3 seats, Candlewake (preview) ticked. I played the Aurel Crown against the Candlewake and the Thornmane Clans (both Computer, Normal).

## 1. How far I got
- I played turns 1 to 20 in full and stopped at the start of turn 21. No crashes or freezes, and `errors` printed nothing all game.
- Result: still going, and I'm ahead. I knocked the Thornmane Clans out by storming their capital Fangridge on turn 19 (`113143_t20_start.png`). At turn 21 the standings read: me 11 provinces, +90 land, 77 fighters; Candlewake 6 provinces, ~73 fighters seen (`113247_t21_stand.png`).
- Time per turn: about 2-4 minutes of my own clicking, plus 20-30 s for the turn to resolve. The early turns were slower because I was reading everything.
- Story of the game: I grabbed the free provinces (Larkhill, Highgate, Gloamwood). The Clans tried to storm my capital on turn 10 and lost their whole army (`111250_t10_rep.png`). I took Goldmead, Hollowcross, Oakenshaw and Midfold, swore the Oath of the Forge (Iron Knights), and then lost Midfold to the Candlewake and Ravenhold to the Clans. After that I massed 31 Iron Knights in one stack, retook Ravenhold, and walked into Fangridge.

## 2. Broke
- **The Plan panel opened without its bottom half** on turn 2. The gold summary and the "Seal the orders" button were missing, and map labels showed through the panel as ghosts. Clicking "Seal in the Plan" did nothing. Closing the panel and reopening it fixed it (`110004_t02_seal2.png`).
- **The map shrinks to a thin strip** when the Chronicle/Plan panel first opens on turn 1, and province labels pile on top of each other (`105730_t01_end.png`).
- **Recruit location picker misfired.** On turn 14 I clicked the "Highgate (keep)" row, then Knights, and the knights went into the Crownkeep queue instead ("7 of 8 at Crownkeep") (`112147_t14_plan2.png`). Doing the same thing from Highgate's own card earlier had worked.
- **Buttons move between panels, so I misclicked.** On turn 11, the spot where March had been was now "Cast a ritual..." and I opened the ritual window by accident (`111530_t11_mid.png`). On turn 16 the recruit list lost a row, so my "Iron Knights" click bought Sunstone Adepts.
- **The army stayed in march mode after I ordered a merge.** On turn 16 I clicked Crownkeep only to select it, and that became a King's Roads march order for the entire Highgate army. I only caught it in the Plan list (`112557_t16_plan.png`).
- **Two forecasts for the same fort disagreed** on turn 14. The army card for my Midfold garrison said "close, won 3 of 6, about 10 of your 11 fall" (`112024_t14_1st.png`). The fort panel said "likely win, won 24 of 24" (`112038_t14_fort.png`). I couldn't tell which one to believe.
- Small one: the Adepts recruit tooltip header said "Can't recruit at Highgate" while it was showing the order I had already placed. It also said "Sunlance: not researched", though my ruler knows Sunlance (`110828_t07_rec2.png`).

## 3. Confused me
- **Recruits form a new army with no commander** instead of joining the army in the city. Nothing warned me. I only noticed when "Crown's 3rd" appeared, and then had to learn merging. The merge button says "no march", and the tooltip explains that well enough.
- **Yellow numbered circles on the map.** My order tokens and the Chronicle "pins" look the same, both small gold numbered circles (`110341_t04_pin.png`). Hovering the pin explained it, but at a glance I couldn't tell my orders from news.
- **Research.** After my pick finished, it moved on to Remount Stables "auto" without asking. Later it said "You hadn't picked anything" even though I had. Then on turns 11 and 18 it just sat on "pick one". I never worked out when it picks for me and when it doesn't.
- **Magic.** Sunlance shows a "Research this" button but is also listed as always known for the Ever-Regent. I never cast a ritual on purpose.
- **Sworn Vassals flag.** The Clans took Goldmead from the neutral garrison that I had been told was a "likely loss" for me. The tooltip named the Thornmane mandate but not why it worked.
- **Coming home to my own capital.** On turn 9 the forecast said my army would arrive "alone, outside walls" and be wiped. Why would it be outside the walls of my own capital? (`111157_t09_mv.png`)
- **A fight I never saw.** On turn 18 the Clans suddenly owned Midfold, Threeways and the land around them, taken from the Candlewake. The Standings still said "You have not seen or heard of a battle between the Clans and the Candlewake yet" (`112850_t18_stand.png`). Something big happened next door and the game didn't tell me.
- **The first-contact popup with the Candlewake** is a wall of text (`110411_t05_start.png`). I skimmed it and remembered nothing.
- **Odd forecast on turn 18.** Marching 31 Iron Knights to Threeways said "if the Clans' ~28 come too: likely loss". 31 armoured knights losing to 28 surprised me, and the reason was cut off.
- **The game's own help worked well** for single hovers: every province, army and button had a tooltip, and F1 leads to the codex. It didn't help with how systems fit together: auto-research, recruits forming a new army, and order pins versus news pins.

## 4. Dull or annoying
- Two steps to end a turn every time: End turn, then Seal in the Plan / Seal the orders.
- Recruiting knights one at a time, or with +5/Max, then checking that they went to the right city.
- The left card panel covers about a third of the map. Armies underneath it can't be clicked, so I kept closing and reopening it.
- Long tooltips (5-8 lines) appear on every hover over the map, including when I'm only trying to aim a march.
- The map scrolls when the panel opens or closes, so the same screen position isn't the same province from one click to the next. That caused several of my misclicks.

## 5. Liked
- **The Oath preview screen** (`111448_t11_swear.png`). It shows what I gain and what I lose, a before/after unit table, art, and the income change. This is the best screen in the game.
- **Battle forecasts on hover**, like "likely win · won 24 of 24 test battles · ~4 of 31 fall". They really drove my decisions, and the danger warnings ("the Clans' ~15 at Grimtor could storm Ravenhold") saved me twice.
- The battle report and "why did that happen" text after battles (`111250_t10_rep.png`).
- King's Roads dashed routes and the siege/storm checkbox flow.
- The Standings popup. It's honest about what I can and can't see.
- The "You put a rival out" moment, and the end-of-plan gold summary that tells me exactly what I'll have next turn.

## 6. Top 5
1. **Keep buttons in fixed places and end march mode after any other order.** Misclicks cost me units and orders more than once.
2. **Let recruits join the army already in the city, or ask.** At least say clearly that recruiting makes a new army.
3. **Fix the Plan panel** (missing bottom and Seal button on first open) and the map squashing when the Chronicle opens. Then merge End turn and Seal into one click, keeping a review option.
4. **One forecast per situation.** If the army card and the fort panel disagree, show one number and why.
5. **Tell me about rival-vs-rival wars.** If land changes hands between the AIs, put a line in the Chronicle and Standings. Also make research behaviour clear (auto or not, and when).

## 7. Closing questions
**(a) Who were my opponents, and what did I learn about each?**
- **Thornmane Clans** (blue, square emblem, ruler "the Ninth Fang"). Very aggressive early: they grabbed about 6 provinces fast. They threw 11 fighters at my capital on turn 10 and lost them all. Their mandates were Blood Frenzy, Iron Discipline and Sworn Vassals. Sworn Vassals seems to let them take neutral holds cheaply. They cast Bloodrot on Midfold. Late on they had a ~15-20 ruler stack that took Ravenhold and then Candlewake land. Their capital was thinly held (~6) when I arrived, and they went out on turn 19.
- **Candlewake** (gold, triangle emblem). Slower, with odd units (Wickwardens, Hundred-Wick, Wax Hounds, Guttering Bear, Lamplighter). They have "Deep Wake" harbours where "the dead rise". They besieged and took Midfold from me with about 25 fighters. Their ruler sat with ~10-25 near Paleford next to my Gloamwood for many turns but never attacked me. I never saw their capital, the Long Vigil, up close.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
Who was winning, yes, roughly. The Standings hover gives provinces, land and fighters, and province colours are public. Who was next door, yes, from the colour washes and the "≈N" plates. Ganging up, no. I couldn't tell whether the AIs were fighting each other. The Standings said I hadn't seen a battle between them, yet the Clans took three Candlewake provinces in one turn. Both AIs fought me at different times, but I can't say whether they were coordinating or just opportunistic.

**(c) What did I never understand?**
- When research auto-picks.
- What magic/rituals are for in practice. I never cast one on purpose.
- How Sworn Vassals took a hold I couldn't.
- Why my army returning home would be "outside walls".
- What "kept power" on rulers means.
- What the numbers on the yellow pins mean at a glance.
- Which of the two Midfold forecasts was right.
