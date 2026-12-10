# Ascendant, first evening: Candlewake on Noonfork (3 seats), session r11

Shots are in this folder (OUT = /tmp/claude-0/s/836531724567/scratchpad/out11). My running notes are in notes.md.

## 1. How far I got
- I played turns 1 to 32 in about 55 minutes (11:34 to 12:29 UTC), so roughly 1.5 to 2 minutes a turn. Each end turn took 20 to 25 s to resolve.
- **Result: I lost on turn 32.** The Thornmane Clans took my capital, the Long Vigil, with about 93 fighters (122919_t33.png). The final standings were Clans 8 provinces and 125 fighters, Crown 8 provinces and 68 fighters (122928_final_stand.png).
- How the game went: from turn 1 to turn 10 I won every fight and took Chimehill, Paleford, Gloamwood, Ashgate, Midfold, Highgate and Hollowcross. At turn 8 I was tied first on 6 provinces (114826_standings.png). From turn 12 the Clans' 15-man stack, which later grew to 45, 60 and 90, rolled me back from the east while the Crown's ~30 came from the north. By turn 18 I had 3 provinces against Clans 10 and Crown 5 (120826_stand18.png). I came back to 6 provinces on turns 21 to 28, then the Clans' 90-stack walked into my capital.

## 2. Broke
- **No crashes or freezes.** `errors` printed nothing every time I checked (turns 11, 20, 33).
- **Text cut off:** when two Danger warnings stack in the top-left popup (turn 17), the text runs past the bottom edge of the box (120555_t17.png).
- **Army plates pile up at the capital** and cover each other. Five plates at the Long Vigil overlap, and I had to click a plate to fan them out, then guess which was which (121219_st20.png). The first time, I thought the click had done nothing.
- **Button positions move between card types.** On an ordinary army card March is the first button (x≈147). If the card also has Recruit, March is second (x≈250). On the ruler's card the second button is "Cast a ritual...". So I clicked the wrong button several times. Once a "march" order silently did nothing (121726_m24.png, the Chimehill card opened instead). Another time I opened the ritual window when I meant to march (turn 5).
- **The "Watch" button opened a battle replay when I meant to click an army.** On turn 8 a click near Midfold opened a past battle's "Why did that happen" view (115014_t8f.png).
- **The ritual tooltip repeats its paragraph twice** (114216_hov_gloam2.png).
- **The first battle replay** ended with the camera zoomed in on a giant candle figure, with no obvious way back except clicking around (113751_battle1b.png).
- **The Plan panel left the map shrunk** to a small picture after I closed it on turn 2. It came back once I clicked on the map.
- **Codex search:** "flame" and "wick" returned "Nothing matches your search", even though Candlewake text talks about flame everywhere (113519_codex_flame.png, 113525_codex_wick.png). "fort" worked.
- **The standings contradict the Chronicle.** At the end the standings tooltip says "You have not seen or heard of a battle between the Clans and the Crown yet" (122928_final_stand.png). But the Chronicle on turn 21 said "The Clans took Gloamwood", which the Crown held, and "The Crown took Threeways", which the Clans held (121326_t21.png).

## 3. Confused me
- **Why my big stacks were so weak.** At turn 22, 37 of my fighters in Ashgate against ~60 Clans was "likely loss, won 0 of 6". At turn 27, 43 at Midfold against ~35 Clans was again "likely loss 0 of 6". The reason given was "Bloodsworn heals half". At turn 29, 43 in a palisade against ~15+5 was only "close", with "~31 of 43 fall" (122345_a29.png). I never learned what makes a Wickwarden weak or strong. The army card gives a "Rough strength" number (598 for 37 fighters), but the enemy plate shows only "≈60", with no strength, so I could not compare them myself. The forecast was always right, but I could not plan ahead without hovering everything.
- **"Arrives alone, outside walls" when moving into my own fort.** On turn 30 I tried to move my 43 into Ashgate, my own keep with 17 already inside. The forecast said "arrives alone, outside walls; if the Crown's ~32 come: likely loss, all 43 fall" (122513_a30b.png). On turn 31 my 17 moving into my own capital was caught outside the walls and lost 15 of 17 (122818_t32.png). The move card does explain it ("If an enemy army arrives there this turn too, you meet outside the walls"), but only deep in a long paragraph. I expected moving into my own fort to be the safe choice.
- **"Guttering" and flame.** On turn 22 the Chronicle said "The Candlewake's 10th is guttering: its regulars lost 60 hp". I didn't know an army loses hit points just by not winning and not being in a harbour. Flame 2/4, harbours, the Wake-Line and Deep Wake are explained on hover. But I never got an overall picture of "keep your armies winning or near home or they burn down".
- **The army plate number doesn't match the fighter count.** On turn 2 the plate said 4 while the card said 5 fighters. On turn 20 plates read 11/37/7/10 and so on. I was never sure whether the plate shows fighters or something else.
- **Research ran out by turn 11.** The path is only 6 nodes, plus the Oath and the transformation. After that I had to find the Magic tab myself (115726_res12.png, 115732_magic.png). By turn 27 there was "nothing left" to research. I expected a longer tree.
- **The ruler's influence.** On turn 3 an 8-army against Paleford was "close 11/24"; adding the ruler made it "likely win 24/24". I didn't know why the ruler mattered so much, and the ruler-alone forecast said likely loss.
- **Recruiting counts as many orders.** On turn 1 the End turn button said "6 orders" for one march and five recruits. The Plan lists every recruit as its own order (120207_plan14.png). That's fine, but noisy.
- **The siege on turn 14 lifted by itself**, and my relief army arrived to "sally found nothing". I couldn't tell why the Clans left.
- **Gold.** Income swung (54, 42, 31, 19, 24, 42, 29, 12) as provinces changed hands. The plan footer ("Gold 62, recruits cost 45, leaving 17. Income +25 → 42 next turn") explained it well.

## 4. Dull or annoying
- Moving every army to the same place one at a time: click the plate, then March (which moves around), then the target, then go back to the stack. On turns 17 and 19 I spent several minutes on this.
- Recruiting means clicking +5 or Max on one unit type. There is no "fill the queue with a mix".
- The long red Danger paragraphs repeat the same unit list in several places (popup, army card and Chronicle).
- Once the Clans had a doom-stack of 60 to 90, every one of my options read "likely loss 0/24" (122840_fort32b.png). The last 5 turns felt like waiting to die.

## 5. Liked
- **The forecasts are excellent.** Hovering a target tells you who could also arrive and the odds both ways, for example "if no one else comes: likely win / if the Clans' ~4 come too: likely loss" (114350_hov_ash2.png). It also covers siege versus storm with the walls countdown (121902_a25b.png) and the fort panel's hold/sally/relief odds (120142_fort.png). I always knew the risk before I acted.
- **The Danger warnings** at the start of a turn told me exactly which enemy stack could hit which of my armies, and what was at stake (115926_t13.png, 122620_t31.png).
- **The Oath screen** with its preview (114535_swear.png), and the research popup explaining an auto-continued pick.
- **The Plan / "Seal the orders" review**, with gold left and next-turn income spelled out (115646_plan11.png).
- **The "Why did that happen" battle view** (115014_t8f.png).
- **The turn playback** with stages (Rituals > Movement > Battles > Sieges > Captures > Recruits).
- **Clear tooltips** on fog ("Glimpsed: you see rival armies roughly, ≈ number").
- **The capital castle and the army figures** look charming.

## 6. Top 5 changes
1. **Show how strong things are on the map**, not only head counts. A strength number or bar on enemy plates and a one-line "why" (heals, +attack when wounded) would let me plan before hovering. As it was, my 37 to 43 men kept losing to 35 to 60 for reasons I only half understood.
2. **Make "moving into your own fort" safe by default, or warn loudly.** Losing 15 of 17 men walking home into the capital, "outside the walls", felt unfair. Put that risk in the short forecast line, not deep in the card text.
3. **Fix army-stack usability.** Overlapping plates at a province, a "select all here / move all to" action, and buttons in fixed positions (March always first) would save many clicks and misclicks.
4. **Teach the flame and guttering loop up front.** For example, show a first-time popup the first time an army gutters, plus a flame bar on the plate.
5. **Warn about the doom-stack earlier.** The standings could say "the Clans have twice your fighters". It should also explain why the AIs never seemed to fight each other while both ate me, or fix the contradiction between the standings and the Chronicle about Clans-versus-Crown battles.

## 7. Closing questions
**(a) What makes the Candlewake different?**
- Armies carry a "flame" (0 to 4) that rises when they win and falls when they don't. Out of a harbour (Wake-Line or Deep Wake land) they gutter and lose hit points.
- The dead rise as free Wickwardens at Deep Wake provinces.
- The living population costs gold.
- Rituals like Kindle (+1 flame) and Bonfire Night (fight as if 1 flame hotter) feed the flame.
- So it pushes you to keep attacking and to stay near your own land. Early on that felt great, a snowball of wins. Once I started losing, it meant my armies wore down while sitting still.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
- Who was winning: yes, the Standings tooltip told me clearly (tied at turn 8, then 3 vs 10 vs 5 at turn 18).
- Who was next door: yes, the province colours and "in sight now" made it clear.
- Ganging up: I couldn't really tell. It felt like both AIs were eating me and not each other, and the Standings even said no Clans-Crown battle had been seen. Yet the Chronicle showed them taking provinces off each other on turn 21. I couldn't tell whether that was real fighting or just walking into empty land.

**(c) What did I never understand?**
- Why my armies were so weak per head against the Clans.
- What the number on an army plate counts.
- Why the turn-14 siege lifted by itself.
- Why the AIs seemed never to fight each other.
- What exactly "Half-Death" (my ruler) does beyond adding a lot of strength in battle.
