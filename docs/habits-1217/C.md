# Habits C: decisions a person would never make

Transcripts: `3w_5.md` (44 turns, beasts won; kingdom out T29, candlewake out T44), `3w_34.md` (33 turns, kingdom won; candlewake out T12, beasts out T33), `pair_candlewake-beasts_25.md` (60 turns, no winner), `pair_beasts-kingdom_11.md` (17 turns, beasts won).

How much was read: `pair_beasts-kingdom_11` and `3w_34` every turn (orders, notes, battles). `3w_5` and `pair_candlewake-beasts_25`: every turn's board summary and every non-routine note and battle/capture line (extracted by script), plus the full text of the key turns. Recruit and research detail was skimmed. Transcript lines are cut at ~230 characters, so some battle lines lose the loser's hit points; where a number is missing I say so.

Notation: "h2" = 2 moves from own capital, "b1" = 1 move from the beasts capital. Fighter counts are from the board summary.

---

## H1. Starts a siege, then walks out the turn the walls would fall (or swaps the besiegers every turn)

The reason given is always the same pair of notes: "Besieging X ... in the open it is close/we likely win" one turn, "Leaving the siege of X ... in the open we likely lose" the next. Walls repair +2/+3 a turn, so every one of these sieges achieved nothing.

1. `pair_candlewake-beasts_25` T36-T37, candlewake. 128 fighters + 2 rams besiege Fangridge (garrison 87): T36 "Besieging Fangridge: its walls (9) drop to 0 in 2 turns, and in the open it is close (47% by a rough guess)"; walls 9 -> 4. T37 "Leaving the siege of Fangridge for Bloodfen: in the open we likely lose (19% by a rough guess) ... (the walls fall this turn)". Walls back to 9 by T38.
2. Same game T49-T50, candlewake. 222 fighters + 2 rams (garrison 121-123): T49 "in the open it is close (49%)", walls 9 -> 4; T50 "Leaving the siege of Fangridge for Bloodfen: ... we likely lose (29%) ... (the walls fall this turn)".
3. Same game T17-T18, beasts. 21 + 3 Wallbreakers besiege the Long Vigil (garrison 16-21), walls 9 -> 3; T18 "Leaving the siege of the Long Vigil for Highcrag: in the open it is close (36%) ... (the walls fall this turn)". Walls repaired to 6.
4. Same game T19-T20, beasts. The same 21 come back: T19 "its walls (6) drop to 0 in 1 turn ... After a long stand-off, even odds are worth a siege", walls -> 0, breached. T20 "Leaving the siege of the Long Vigil for Highcrag: ... we likely lose (14%)". T21 the garrison (31) follows them to Highcrag ("Sallying out ... likely win, 87%") and destroys all 21 (397 hp v 205 hp). Meanwhile 26-33 beasts fighters sat in Fangridge and never joined.
5. Same game T7-T8, candlewake. 4 troops + 1 ram besiege Blackwood (garrison 5 -> 8): T7 "in the open we likely win (20 of 24 test battles)"; T8 "Leaving the siege of Blackwood for Stonegate: ... we likely lose (0 of 24 test battles)".
6. `3w_34` T9-T12, kingdom. T9 besieges the Long Vigil (walls 9, garrison 11) with 6 troops and no engine: "its walls (9) drop to 0 in 9 turns". T10 has both notes in one turn: "Leaving the siege of the Long Vigil for Paleford: in the open we likely lose (0 of 24 test battles)" and "Besieging the Long Vigil ... in the open we likely win (24 of 24 test battles)". The 6 walk out, 8 others walk in and are destroyed by the sally (137 hp beat 4 Knights, 3 Crossbowmen, Spearmen, 107 hp). T11 the first 6 walk back in ("19 of 24"). T12 they walk out again ("0 of 24") while 9 fresh ones walk in and storm. That last swap worked.

What a person would do: decide before marching whether the open battle is acceptable. A siege forces that battle when the walls reach 0. If it is acceptable, stay; if not, don't go. Nobody goes twice and leaves twice.

Instances: 6 sieges abandoned or rotated (5 in the unfinished game, 1 in `3w_34`).

### Why `pair_candlewake-beasts_25` never finished (verified)

- T4-T11: both sides sit on 4 provinces, income 31 each, for eight turns. Candlewake keeps 9-12 fighters in the Long Vigil under "Holding back from Thornvale: its garrison is too strong for now (8% to win)". On T12 it takes Thornvale with 13 fighters (142 hp v 40 hp), a neutral it could have taken at any point.
- T14-T23: the two main armies swap ends of the map. Beasts' 22 take Stonegate, Thornvale, Highcrag and besiege the Long Vigil twice (instances 3 and 4). Candlewake's 30 stand at Bloodfen (b1) on T16 ("Not besieging Fangridge yet: in the open it is close (40%)"; Fangridge held 16), then pull back and retake provinces. Beasts lose their field army on T21.
- T23-T60: beasts hold 2-4 provinces (income 17-32) with everything in Fangridge: 47 fighters on T23, 151 on T60. Candlewake holds 10-12 provinces (income 74-89) and goes from 68 to 350 fighters. Its main stack circles Fangridge at distance 1-3 for 37 turns: Deepwood, Greenglade, Thornvale, Wildmoor (T27-T31), Ironspike (b1, T31; pulled back T32 with 106 v 81: "Pulling back from Ironspike to Wildmoor: a stronger enemy army is next to it"), Ironspike again (T34-T35), siege (T36), out (T37), Bloodfen, Deepwood, Greenglade, Thornvale, Stonegate, Blackwood, Ebonpeak (b1, T44), Blackwood (T45-T47), Ebonpeak (T48), siege (T49), out (T50), then Bloodfen (b1) and Deepwood alternately until T60.
- Candlewake's own estimate of the same match-up, turn by turn: T32 20%, T35 34%, T36 47%, T37 19%, T38 23%, T43 5%, T45 13%, T49 49%, T50 29%, T51 37%, T52 18%, T54 5%, T57 38%, T58 38%, T59 33%, T60 42%. Its numerical lead went from 1.5:1 (T37) to 2.2:1 (T60) and the estimate never moved outside noise. It marches in when the number drifts up and out when it drifts down.
- In the same turn it writes "Pressing the win: ... our 189 fighters are 1.3 times the strength" (T42; also T48 "1.6 times", T56 "1.3 times") and "Not besieging Fangridge yet: in the open we likely lose (5% by a rough guess)" (T43).
- Beasts cannot break out. They sortied to Bloodfen on T24 and went home on T26 ("Sending 6 armies from Bloodfen back toward Fangridge"). Their sally estimate on both siege turns was "close, 59%" and "close, 55%", so each side rated itself roughly even and neither would take it.
- Both recruit every turn, so the stand-off only scales up.

Sceptical note: I cannot show Candlewake's estimate was wrong. On T38 its 129 fighters totalled 1050 hp (about 8 each) and beasts' units run 10-13 hp, so 1.5:1 in heads was near parity in hit points. What is verifiable is the behaviour: two sieges abandoned one turn before the breach, and 37 turns with no attempt.

---

## H2. Candlewake marches its host through empty provinces and lets it burn out

Seen in `3w_5` only, but it decided that game.

- T13-T18: 45 -> 90 fighters sit in the Long Vigil. No guttering lines at home.
- T18: "Breaking the stand-off ... (89 units) march out". T19-T24 the stack walks Paleford, Gloamwood, Highgate, Hollowcross, Midfold, Hollowcross. Every capture is "unopposed". It fights nothing.
- T21: "The Candlewake's 1st is guttering: its regulars lost 80 hp ... burns lower: flame 0", with the 9th -48, the 11th -30, the 4th -12. The same again on T22, T23 and T24 (about 176 hp a turn), half that on T25.
- T30: the stack fights for the first time: "Candlewake's 86 Wickwardens, Red Gleaners, 3 Hundred-Wicks, Wax Hounds and 2 Lamplighters (144 hp)". That is 93 fighters with about 1.5 hp each.
- T31: the second host (74 fighters, marched out of the Long Vigil on T29, back on T30, out again on T31) "is guttering: its regulars lost 148 hp" in one turn.
- T34: the first host stands in the breached keep at Bramblewood ("Holding the breach at Bramblewood: the battle there comes this turn"). Beasts' note: "Fighting through the breach ... we likely win (94%)". 625 hp of beasts destroy it; Candlewake goes from 193 fighters to 112.

What a person would do: the faction's own notes say a win feeds the flame ("every turn of waiting burns the flame down", T8). So fight something each turn or stay home. A person does not walk 90 units around for six turns taking empty provinces while the report says they lose 2 hp each per turn.

Instances: 2 hosts ruined this way in `3w_5`. In the unfinished game Candlewake kept its stack fed by storming a keep a turn (T38-T42), so this is not universal.

---

## H3. A clearly larger army sits in the capital while a smaller enemy takes the provinces

The note is "Keeping the garrison in X: an enemy army at Y is two/three moves away", every turn.

1. `3w_34` T3-T9, beasts. After two captures the whole army and the ruler go home on T3 and stay seven turns (9 -> 24 fighters). 3 provinces, income 27 flat, while kingdom reaches 58. The "enemy army ... three moves away" was 4-7 Candlewake. The neutrals two moves out (Bramblewood, Threeways) go to Candlewake. On T8 and T9 it sacrifices 8 ruler power "because our income is 27 gold against 55/65".
2. `3w_34` T17-T25, beasts. 34 -> 88 fighters parked in Fangridge ("an enemy army at Bramblewood is two moves away"; that force was 17-19 on T17-T20). Meanwhile the ruler's 22 are destroyed at Ravenhold (T22) and 19 more at Highgate (T25). Three groups, never joined.
3. `3w_34` T17-T21, kingdom. Crownkeep holds 31, 38, 46, 48, 56 on successive turns. Beasts' 23-24 stand at Larkhill (1 move), Highgate, Hollowcross and Oakenshaw and take Larkhill, Gloamwood, Paleford, the Long Vigil, Hollowcross and Oakenshaw. Notes: "Not besieging Highgate yet: in the open we likely lose (5% by a rough guess)"; T17 "Casting Dawn Blessing on Crownkeep ...: the main army at Crownkeep will attack next turn" (it did not). It marches on T22.
4. `3w_5` T13-T18, candlewake. Provinces 8 -> 3 while fighters go 41 -> 92, nearly all in the Long Vigil. Beasts had 30-53 fighters in total, spread over 5-6 provinces, biggest field group 14-19. T14: 53 march to Paleford; T15 "Sending 4 armies from Paleford back toward the Long Vigil: enemy armies are closing in on it".
5. `3w_5` T18-T20, kingdom. One beasts raiding army of 14 (140-166 hp) sits at Goldmead, next to Crownkeep, for three turns. Crownkeep holds 17, 24, 28. T18 "Not attacking the enemy at Goldmead (odds: close, 36%)"; T19 "odds if attacked there: likely win, 100%" plus a Dawn Blessing "will attack next turn"; T20 holds. That one raider took Gloamwood, Highgate, Hollowcross, Oakenshaw, Goldmead, Oakenshaw again and Ravenhold (T13-T21).
6. `3w_5` T22-T29, kingdom. 40 -> 64 fighters in Crownkeep on 1-3 provinces until it is stormed. By then beasts' main army was bigger, so this stretch is only the consequence of item 5.
7. `pair_beasts-kingdom_11` T11-T17, kingdom. 37 -> 57 in Crownkeep on 4-5 provinces. The walls go 9 -> 0 in three turns with no sally.
8. `pair_candlewake-beasts_25` T4-T11, both sides (see H1).

Instances: 8 stretches of 3-9 turns. All four losers did it.

---

## H4. Attacks on odds that count only who is in the target province, then meets the army next door

1. `3w_34` T22, beasts. "The Great Thornmane attacks Ravenhold with the main army (odds ...: likely win, 95%)" and "Storming Ravenhold now: over walls of 6 (odds: likely win, 100%, 24 of 24 test battles)". Kingdom's 44 arrive from Bramblewood by road the same turn (585 hp) and destroy the main army and the ruler. Beasts' own note that turn says "an enemy army at Bramblewood and Ravenhold is two moves away", so they were not in fog.
2. `3w_5` T13, kingdom. "Storming Gloamwood now: over walls of 3 (odds: likely win, 96%, 23 of 24 test battles)" against 4 Candlewake. Beasts' 19 at Midfold, adjacent, arrive the same turn: "outside the walls" 275 hp beat kingdom's 14 (160 hp).
3. `3w_5` T21, kingdom. "Storming Bramblewood now: its relief army at Ashgate could reach it this turn (odds: likely win, 83%, 20 of 24 test battles)". The relief army reaches it; garrison plus relief (189 hp) destroy all 16. The note names the army that killed it.
4. `3w_34` T10, kingdom. "in the open we likely win (24 of 24 test battles)": 8 walk into a siege against 11 defenders and die (also H1 item 6).
5. `3w_34` T12, candlewake. "Sallying out of the Long Vigil ... (odds: likely win, 83%, 20 of 24 test battles)" against the 6 besiegers seen at the start of the turn; kingdom had 13 more next door and swapped 9 fresh in. The sally lost (113 hp v 127 hp) and so did the capital.
6. `3w_34` T23-T25, beasts. 19 walk Highgate -> Larkhill (next to 64) and on T25 back to Highgate ("Pulling back from Larkhill to Highgate: a stronger enemy army is next to it"), straight into 49 arriving there: 634 hp v 207 hp.

Checked and not counted: `3w_5` T8 Candlewake storms Highgate at "close, 58%, 14 of 24" and loses 9. That was a stated coin flip. `pair_beasts-kingdom_11` T17 beasts win a "53%" breach fight.

Instances: 6. Cost: about 22 + 14 + 16 + 8 + 10 + 19 fighters, one ruler, one capital.

---

## H5. The main army leaves, or stays away from, a capital that its own notes call threatened

1. `3w_34` T11-T12, candlewake (eliminated). T11 the capital has 4 fighters and the note "Holding the Long Vigil ... (odds as defender: likely loss, 0%)". 8 fighters with the ruler stand at Ashgate (h2) and hold, and 6 more join them. T12 all 14 move Ashgate -> Midfold (h3), away from home: "Pulling back from Ashgate to Midfold: a stronger enemy army is next to it". The capital falls that turn. Candlewake leaves the game with 16 fighters, the ruler among them, untouched.
2. `3w_5` T42-T44, candlewake (eliminated). T41 it has 164 fighters behind walls of 9. T42 "Breaking the stand-off ... (171 units) march out of the Long Vigil" to Chimehill, leaving the ruler and 13; beasts' 95 are at Hollowcross. T43 the 172 stand still (the note says "Besieging Ashgate ... we likely win (77%)" but no army moves; the turn went on merge orders). T44 "Gathering against the Thornmane Clans' 114 units at Paleford: ... come back to the Long Vigil, meeting them outside the walls". The battle is "outside the walls, as an army arrived and the garrison came out to fight beside it", beasts 1671 hp win, the ruler dies, Candlewake is out. Staying put on T42 would have made beasts storm walls of 9 against all of it.
3. `pair_candlewake-beasts_25` T16-T20, candlewake. T17 "Holding the Long Vigil: ... (odds as defender: likely loss, 0%)" with 16 inside and beasts' 21 + 3 Wallbreakers arriving. The main army (30, ruler) goes Bloodfen -> Deepwood -> Wildmoor (to take a neutral) -> Blackwood -> Stonegate, 3 moves from home throughout, while the walls go 9 -> 3 and then 6 -> 0. It survived only because beasts walked off twice.
4. Same game T43, beasts. All 108 fighters and the ruler leave Fangridge for Ironspike to catch a 1-unit army ("Sallying out of Fangridge to destroy the enemy army at Ironspike (odds: likely win, 95%)"; it had already left), leaving 2 fighters in the capital with Candlewake's 86 at Blackwood, two moves away. Candlewake moved to Ebonpeak (b1) that turn; beasts got home first. A near miss.
5. `3w_34` T14, kingdom. All 18 fighters walk out of the just-captured Long Vigil (citadel, 12 gold) to neutral Chimehill. T18-T19 one beasts unit walks into Paleford and then the Long Vigil unopposed.
6. `3w_5` T22-T29, beasts. Fangridge held by 0-3 fighters for eight turns while the whole army was abroad. Not punished; see "not counted" below.

Instances: 6. Two of them are eliminations.

---

## H6. Doom-stack shuffle: back and forth between the same provinces, "Pulling back ... a stronger enemy army is next to it"

"Pulling back from" appears 78 times and "Massing at" 68 times in the four games.

1. `pair_beasts-kingdom_11` T4-T11, kingdom main army: Thornvale -> Highcrag -> Thornvale -> Highcrag -> Crownkeep -> Westwatch -> Stonegate (storms it, T9) -> Westwatch -> Crownkeep. The ruler separately: Highcrag -> Crownkeep -> Rivermarch -> Crownkeep -> Westwatch. Eight turns, net nothing; it lost by T17.
2. Same game T6-T8, beasts: the 14-stack goes Fangridge -> Bloodfen -> Fangridge -> Ironspike.
3. `3w_34` T26-T32, kingdom, already winning 135 v 82. The 57-stack goes Larkhill -> Goldmead -> Ravenhold -> Grimtor (next to Fangridge, T28) -> holds ("Not besieging Fangridge yet: ... likely lose (22%)") -> back to Ravenhold on T30 ("Pulling back from Grimtor to Ravenhold") -> Grimtor on T31 -> siege on T32. The second stack of 48 tours Highgate -> Gloamwood -> Paleford -> the Long Vigil -> Ashgate -> Threeways -> Grimtor as one blob to retake empty provinces. Seven turns to start a siege it won in two.
4. `3w_34` T12-T22, beasts. The ruler's 23 tour Ashgate -> Midfold -> Hollowcross -> Highgate -> Larkhill (k1; holds T17 at "odds if attacked there: close, 43%") -> Highgate -> Hollowcross -> Oakenshaw -> Ravenhold, where they die.
5. `3w_34` T26-T29, beasts. 82 fighters go Fangridge -> Redfallow, stand three turns, go home. Provinces drop 10 -> 2 around them.
6. `3w_5` T29-T34, candlewake. The second host goes Long Vigil -> Paleford -> Long Vigil -> Chimehill -> Long Vigil -> Chimehill; the first goes Bramblewood -> Ashgate -> Bramblewood.
7. `pair_candlewake-beasts_25` T24-T60, candlewake (see H1).
8. Same game T38-T42, candlewake. The 86-128 stack follows a 5-12 unit raider around a ring (Deepwood, Greenglade, Thornvale, Stonegate, Blackwood), each turn storming the keep the raider left the turn before; twice the storm "was called off: nobody was left inside the walls". The raider takes the next keep each turn.

Instances: 8 stretches, roughly 70 army-turns.

---

## H7. Token garrisons fed to the stack next door, and recruits ordered into forts about to fall

The note: "Keeping the X's Nth in Y: an enemy army at Z could reach this keep this turn, and anyone takes an empty fort by walking in."

Token garrisons (examples; all verified from battle lines):
- `3w_34` T11 Candlewake leaves 1 Hundred-Wick (28 hp) in Bramblewood against 24 beasts (406 hp). T12 a Guttering Bear (2 hp) in Ashgate v 369 hp. T15 kingdom leaves 2 units (21 hp) in Highgate v 383 hp. T16 beasts leave 4 wolves (36 hp) in Bramblewood v 239 hp.
- `pair_beasts-kingdom_11` T9: 3 Fangthrowers (24 hp) and a Wallbreaker, bought there the turn before with kingdom's 16 adjacent, v 216 hp.
- `3w_5`: T14 3 Knights v 149 hp; T20 2 Knights v 140 hp; T21 two units with 2 hp v 132 hp; T26 and T27 one Wickwardens (1 hp) v 1114 and 1127 hp; T32, T38, T39, T40 (twice): 1-4 Wickwardens v 444-1378 hp.
- `pair_candlewake-beasts_25` T39, T40, T41: three turns running, a 2-4 unit Candlewake garrison walks out of its keep and "died on the ... border" swapping places with the raider (24, 28, 34 hp v 111, 69, 62 hp).

Count: about 25 garrisons of 1-4 units across the four games.

Recruits into a fort that falls the same turn ("order was rejected: X is not ours"): 25 turn-and-fort cases, about 80 unit orders.
- `3w_5` has 13 cases. The worst run is T37-T41: five turns in a row Candlewake orders recruits at the fort beasts' 94-stack takes that turn (Ashgate x4, Midfold x2, Gloamwood x4, Highgate x4, Hollowcross x2 + Oakenshaw x4). Gold sits at 89-98 on an income of 40-61.
- `3w_34` 5 cases; the unfinished game 5; `pair_beasts-kingdom_11` 2 (T5 kingdom orders 45 gold of recruits at Stonegate, a keep it had left empty with beasts adjacent; it recruits nothing that turn).

What a person would do: pull the last unit out when the 20-to-1 stack is adjacent, and recruit at the capital.

---

## H8. Reinforcements parked one or two moves behind the fight

1. `pair_beasts-kingdom_11` T14-T17, beasts. 50-54 besiege Crownkeep; own estimate "close (60%)", "(48%)", "(53%)". 20 -> 26 fighters stand at Stonegate, two moves back, all four turns: "Massing at Stonegate before pushing on to Crownkeep: the road ahead is guarded by stronger armies". The deciding battle was fought at a stated coin flip without them. It won.
2. `3w_34` T17-T25, beasts (H3 item 2).
3. `pair_candlewake-beasts_25` T17-T20, beasts: 26-33 in Fangridge while 21 besiege at "36%" and "14%" and leave (H1 items 3-4).
4. `3w_34` T5-T10, candlewake: "Massing at Bramblewood before pushing on to Fangridge" six turns running while kingdom opens the siege of its capital.

Instances: 4.

---

## H9. Three-way play

1. `3w_34` T11-T12, beasts pile onto the faction the leader is killing. Kingdom (income 58) is besieging Candlewake's capital; beasts (income 27) attack Candlewake's Bramblewood and Ashgate. Kingdom takes the capital and the elimination; kingdom retakes both of beasts' gains on T15-T16 and has twice beasts' income from then on.
2. `3w_5` T13-T29: the two smaller factions never act against the leader together. Beasts hold 9-13 provinces. Kingdom's only move at beasts is 16 fighters at Bramblewood (T20-T21, destroyed). Candlewake's 90 hover at Highgate (k2) on T25-T26, and the kingdom's notes those turns are "Guarding Crownkeep: the Candlewake's 96 units at Highgate could stand next to it", while beasts take Candlewake's Gloamwood and Highgate, then Larkhill, then Crownkeep. Each victim was pinned at home by the other victim.

Instances: 2.

---

## H10. Ruler thrown away early, or left alone

- `3w_5` T4, beasts: the Ninth Fang (0 kept power) "fell in the battle at Threeways, though the Thornmane Clans won it", a fight for a 6-gold neutral. The ruler order that turn was rejected ("not on the map").
- `3w_34` T2, kingdom: the Ever-Regent attacks Oakenshaw with 2 units (54 hp v 56 hp). T3 note: "No ruler this turn: The Ever-Regent re-forms at Crownkeep at the end of turn 6". The battle line is cut before it says so; the death is inferred from that note.
- `3w_5` T15 and T17, kingdom: the Ever-Regent stands alone at Goldmead (1 unit) with beasts' 14 at Highgate and Oakenshaw; T17 "its defenders (the Ever-Regent) marched out to Crownkeep, and the Clans' 6th marched in". A near miss.
- `pair_candlewake-beasts_25` T50-T52, candlewake: the ruler with 1-2 units at Wildmoor and Deepwood (b2) while the host is elsewhere. Not punished.
- `3w_34` T22, beasts: ruler lost with the main army (H4 item 1).

Instances: 2 early deaths, 2 exposures, 1 loss in a bad attack.

---

## H11. Notes that contradict the orders or each other

- `3w_34` T10 kingdom: "Leaving the siege ... (0 of 24)" and "Besieging ... (24 of 24)" for the same fort in the same turn. Same pattern T12.
- `3w_34` T27 and T28 beasts: "Storming Bramblewood now ... (odds: likely win, 95%)" with no move or storm order; the 82 stand at Redfallow.
- `3w_34` T17 kingdom and `3w_5` T19 kingdom: Dawn Blessing cast because "the main army at Crownkeep will attack next turn"; no attack follows.
- `3w_5` T43 candlewake: "Besieging Ashgate ... we likely win (77%)"; nothing moves.
- `pair_beasts-kingdom_11` T10 kingdom: "Keeping the Crown's 5th in Stonegate", order moves the 5th to Westwatch. T14: "odds if attacked there: likely win, 83%" and "odds as defender: likely loss, 33%" for the same place. T17: "the Crown's 7th heads for Wildmoor", order sends it to Deepwood.
- `pair_candlewake-beasts_25` T57-T58: beasts "odds if attacked there: likely loss, 0%" and "odds as defender: close, 65%" for Fangridge; candlewake rates the same attack 38%.
- "(5% by a rough guess)" appears 62 times and looks like a default, not an estimate. It is given for 86 v 108 (T43) and 274 v 133 (T54) in the unfinished game, where neighbouring turns say 37-49%.
- "Breaking the stand-off: ... the Clans' 5th (1 unit) marches out" (`3w_34` T11) and "(2 Spearmen)" with the capital's walls at 1 (`pair_beasts-kingdom_11` T16). The note is used for one-unit walks.

Instances: about 14 specific contradictions, plus the default 5%.

---

## Looked for and not counted

- Hoarding gold: not seen at scale. Gold is usually 1.0-1.5 turns of income. The visible surpluses (`3w_5` Candlewake T38-T42; kingdom about 70 over income late in `3w_34`) follow from rejected recruit orders or per-fort recruit limits.
- Ignoring an empty rival capital: in `3w_5` Fangridge held 1-12 fighters on T22-T33 with Candlewake's 93 at Bramblewood (b2) on T29-T33. Not counted as a missed kill: that stack had 144 hp in total (H2).
- Kingdom's retreat from Stonegate (`pair_beasts-kingdom_11` T10, 16 v 27 adjacent) and beasts' retreats to Fangridge in `3w_34` T29 were sound.
- Recruits shown as many 1-3 fighter armies in one province are mostly cosmetic: they fight together. Candlewake's notes say it keeps them apart on purpose for flame.
- Fog: I found no bad attack explained by an unseen enemy. In H4 items 1 and 3 the attacker's own notes name the army that then beat it.

---

## Ranking by cost

Verified from the transcripts:

1. H5 (main army away from, or walking out of, the capital): two eliminations directly (`3w_34` Candlewake T12, `3w_5` Candlewake T44), two near misses.
2. H2 (host burns out on the march): about 900 hp lost with no enemy involved; turned the largest army in `3w_5` (90-190 fighters) into nothing. It set up item 1's second elimination.
3. H3 (bigger army sits at home): all four losers. 3-9 turns each, 5-8 provinces lost unopposed each time (beasts and kingdom in `3w_34`, Candlewake and kingdom in `3w_5`, kingdom in `pair_beasts-kingdom_11`).
4. H4 (odds ignore the army next door): about 90 fighters and a ruler in six battles; `3w_34` T22 cost beasts their field army and, eleven turns later, the game.
5. H1 (sieges abandoned at the breach): the whole of the 60-turn non-result (37 turns of circling), beasts' 21-fighter army in that game, and 8 kingdom fighters in `3w_34`.
6. H6 (shuffle): about 70 army-turns; it delayed kingdom's win in `3w_34` by about 7 turns and used up kingdom's whole game in `pair_beasts-kingdom_11`.
7. H7 (token garrisons, recruits into falling forts): about 25 small garrisons and about 80 recruit orders lost.
8. H9, H8, H10, H11: real but smaller, or unpunished in these games.

Inferred, not verified:

- That Candlewake would have won the unfinished game by staying in either siege. Beasts' own sally estimates (59%, 55%) say it was close; only the refusal is certain.
- That beasts would have held out in `3w_34` had the Fangridge garrison joined the ruler's army before T22. The numbers (22 + 55 v 44 at Ravenhold) suggest so.
- That Candlewake's host in `3w_5` would have stayed intact at home. No guttering lines appear for the turns it sat in the Long Vigil, but I did not find the rule stated.
- That the Ever-Regent died at Oakenshaw on T2 of `3w_34` (cut line; inferred from the "No ruler" note).
- That "(5% by a rough guess)" is a fallback value.
