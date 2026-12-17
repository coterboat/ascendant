# B: decisions a person would never make (5 computer-vs-computer games)

Coverage. Read every turn: 3w_52 (11 turns), pair_kingdom-candlewake_17 (14), pair_beasts-candlewake_3 (19). pair_candlewake-kingdom_8 (36): every turn's totals, plus orders and notes for T3-T36 with armies under 10 hidden from T20. 3w_13 (57): every turn's totals and every battle line; orders and notes for T1-T19, T23-T27, T49, T55-T57; for T20-T57 otherwise only the de-duplicated notes of each side. "Notes" are the computer's own stated reasons. Lines are cut at ~230 characters, so some battle results are known only from the next turn's fighter counts.

Not checked: which provinces are adjacent (I only have "moves from capital"), and what each side could see through fog.

---

## 1. Sending a 1-3 fighter army into its own capital on the turn the enemy arrives, which pulls the whole garrison out from behind the walls

Every "outside the walls, as an army arrived and the garrison came out to fight beside it" line in these five games (4 of 4) follows a tiny army being ordered into the capital that turn. All four lost the capital that same turn.

| File, turn | Faction | Order | Garrison dragged out | Walls thrown away | Note |
|---|---|---|---|---|---|
| 3w_52 T11 | kingdom | `move kingdom-3 (2) Larkhill -> Crownkeep` | 20 | 9 (attacker's note: "drop to 0 in 3 turns") | "meeting them outside the walls if they attack, with the garrison inside behind them (odds as defender: close, 47%)" |
| 3w_52 T11 | beasts | `move beasts-10 (3) Grimtor -> Fangridge` | 5 | 9 | same wording, "likely loss, 13%" |
| pair_kingdom-candlewake_17 T14 | candlewake | `move candlewake-7 (1) Ironspike -> the Long Vigil` | 43 | 9 (3 turns) | same wording, "likely loss, 0%" |
| 3w_13 T57 | kingdom | `move kingdom-29 (2) Goldmead -> Crownkeep` | 130 | 6 | "Pulling back from Goldmead to Crownkeep: a stronger enemy army is next to it"; "Holding Crownkeep ... likely win, 83%" |

- The note says the garrison stays "inside behind them"; the report says it came out. The note contradicts the result every time.
- In 3w_13 the besieger had walked away from Crownkeep three times before (habit 2). The 2-fighter move ended a 57-turn game.
- A person leaves the straggler outside, or moves it a turn earlier.
- **4 instances, 4 capitals lost, 3 games decided** (3w_52 twice, seed 17, 3w_13). That the arrival is the cause is my inference from the report wording; the 4-of-4 coincidence is verified.

## 2. Starting a siege of the enemy capital, knocking the walls down, and walking away the next turn

The walls repair to 9 within two turns, so each walk-away costs the whole approach.

| File | Siege starts (own odds note) | Leaves (note) |
|---|---|---|
| pair_candlewake-kingdom_8 | T23, 66 troops, walls 9->4, "close (41%) ... even odds are worth a siege" | T24 "Leaving the siege of Crownkeep for Highcrag: in the open we likely lose (25%) ... (the walls fall this turn)" |
| pair_candlewake-kingdom_8 | T29, 110 troops, "close (44%)" | T30 leaves, "(29%)" |
| 3w_13 | T23, 56 troops, "close (57%)" | T24 leaves, "(17%)", while a note the same turn says "our 147 fighters are 1.7 times the strength of the Aurel Crown's 59" |
| 3w_13 | T25, 98 troops, "we likely win (75%)" | T26 leaves, "(30%) ... (the walls fall this turn)" |
| 3w_13 | T55, 322 troops, "close (58%)" | T56 leaves, "(24%)", with 532 fighters against 130 |

- Also 3w_13 T49, "Leaving the siege of Highgate for Hollowcross" (a keep, not a capital).
- The test for marching in and the test for staying disagree by 15-45 points one turn apart. A person decides once.
- When the besieger finally stayed it won: seed 8 T35 at its own "close (39%)", 3w_13 T57 at 66%.
- Sceptical note: the defender ordered a sally every time (at 58-78% by its notes), so leaving may have been right on the day. The blunder is the repeated entry.
- **5 capital walk-aways (+1 keep).** Seed 8: T24-T34 lost, 11 turns. 3w_13: first siege T23, win T57, 34 turns.

## 3. Sitting in the capital for many turns with the bigger army

- **pair_candlewake-kingdom_8, kingdom.** No move orders at all on T4, T5, T6 (8-11 fighters home, 3 provinces, neutral Highcrag next door at 95%) and on T11, T12, T13 (29-37 home; Candlewake had 25-32 in total, in stacks of 10/6/5; Stonegate held by 5 two moves away; Candlewake's capital garrison 0-3). Only note: "Keeping the garrison in Crownkeep: an enemy army at Stonegate is two moves away." Kingdom held 2-4 provinces for 36 turns (income 18-32 against 74-88) and lost.
- **pair_beasts-candlewake_3, beasts.** T7-T14: 13 growing to 34 fighters in Fangridge, no army moves T11-T14, income 32-39 against 59-83. On T7 Candlewake's largest stack was 6, two moves away, and Candlewake itself "pulled back from Wildmoor: a stronger enemy army is next to it". Lost.
- **3w_13, beasts.** T4-T10: 8 growing to 30 in Fangridge, no moves, while Ashgate, Bramblewood, Ravenhold, Hollowcross and Gloamwood fell "unopposed". T14-T17: 45-54 home with the kingdom's 16-20 plus its ruler adjacent at Grimtor on T13, T15, T16, T17. Kingdom's own notes there: "we likely lose (10%)", "(26%)", "close (41%)". Beasts' note: "odds as defender: likely win, 93%". Never attacked. Eliminated T19.
- **3w_52, candlewake.** T3-T6: 15 growing to 28 home with 2 provinces, income 18; neutral Paleford (88%) untaken until T7. Note T4 and T5: "an enemy army at Bramblewood is three moves away", but no beasts army is at Bramblewood on those turns (possibly a stale sighting in fog). Beasts went from 3 to 9 provinces. Candlewake still won, because of habit 1.
- **pair_kingdom-candlewake_17, candlewake.** T11-T13: 29 growing to 40 home. On T12 the kingdom's 18 at Ebonpeak were adjacent and the kingdom's own notes said "a stronger enemy army is next to it" and "we likely lose (28%)". No attack. Ebonpeak, Wildmoor and Deepwood fell unopposed, income 44->26. Lost T14.
- **5 stretches in 5 games; 4 of the 5 sitters lost.**

## 4. Guarding the capital with the wrong armies

- **3w_52, beasts, T8-T11.** Fangridge garrison is 1 fighter on T8, T9, T10 while Candlewake's 25-stack walks Chimehill (4 moves) -> Ashgate (3) -> Bramblewood (2) -> Redfallow (1). Beasts keep recruiting at the front (Ravenhold, T7-T9) and march 21 on to Crownkeep. Notes: T9 "Keeping the garrison in Fangridge: an enemy army at Ashgate is three moves away"; T10 "no army of ours is near enough to come back (... likely loss, 17%)". T11 beasts take Crownkeep and lose Fangridge the same turn. A person turns the 21 round on T8 (2 moves from home).
- **3w_52, kingdom, T8-T11.** 9 field fighters walk Oakenshaw -> Hollowcross -> Highgate -> Gloamwood while the beasts' 21 come Ravenhold -> Oakenshaw -> Goldmead -> Crownkeep. T9: 30 gold on a Hollowcross palisade, "Massing at Hollowcross before pushing on to Fangridge". T11, with 21 beasts adjacent to Crownkeep: "Attacking the enemy at Gloamwood with 3 armies (95%)" with 7 fighters against a 3-fighter army that had already left. Crownkeep fell with 22 against 21.
- **pair_beasts-candlewake_3, beasts, T15-T19.** Candlewake's 30 arrive adjacent (and are losing ~52 hp a turn to "guttering"). Beasts: "Fangridge is safe without 2 armies, so they are free to act", then in the same turn "Pulling back from Fangridge to Ebonpeak: a stronger enemy army is next to it". 9 fighters leave, raid Blackwood (T16) and Stonegate (T18), and turn back on T19 "to relieve Fangridge" from two moves away. Fangridge fell T19 in a battle Candlewake rated "close (53%)".
- **3 instances, 3 capitals lost** (3w_52 beasts shares its loss with habit 1).

## 5. Marching out and coming straight back; armies shuttling between the same provinces

- **seed 8, kingdom.** T6-T9: Stonegate keep (6 fighters) besieged by 8; 10-13 plus the ruler sit two provinces away on the King's Roads (the ruler did that trip in one turn on T3). T7 "Breaking the stand-off ... marches out of Crownkeep against an army ... at Stonegate", but the move is to neutral Highcrag; T8 back home; T9 the garrison abandons the keep, "no relief can come within 1 turns". T14-T16: 40 go to neutral Rivermarch, sit, come home; Highcrag and Westwatch fall unopposed behind them. T18-T19: 45 at Highcrag, notes "Besieging Thornvale ... close (51%)" then "(40%)", no order either turn; T20 home.
- **3w_13, kingdom.** Main army (77-106 fighters) makes 13 moves T31-T52 between Crownkeep, Larkhill, Goldmead and Oakenshaw. "Breaking the stand-off ... marches out of Crownkeep against an army of Candlewake at Highgate (95%)" on T31, T33, T36, T43, each followed within two turns by "Sending armies ... back toward Crownkeep: enemy armies are closing in on it". It never reaches Highgate.
- **3w_13, beasts.** T11: 33 march to Redfallow. T12 note "Besieging Bramblewood ... we likely win (80%)", no order. T13 "Not besieging Bramblewood yet: ... we likely lose (5%)", home. Going home was defensible (kingdom's 17 had reached Grimtor); standing still on T12 was not.
- **seed 3, beasts.** Two 1-fighter armies go Bloodfen <-> Deepwood six times T4-T10 without a fight. T8: 30 of 44 gold on a Deepwood palisade they abandon on T9 (razed). The ruler moves five times T2-T6 "to rejoin the main army at" a different province each turn.
- **3w_52.** Beasts Grimtor <-> Ravenhold three times T5-T8; kingdom Goldmead <-> Oakenshaw three times T4-T7.
- **seed 3, candlewake.** "Massing at Deepwood" T10-T13 at 2.7-3.8 times beasts' strength; T14 into Bloodfen, T15 out ("we likely lose 18%"), T16 in, T17 siege. The main army lost about 270 hp to guttering on the way.
- **3w_13, candlewake.** "Massing at Bramblewood before pushing on to Fangridge" on 11 consecutive turns T6-T16.
- **9 stretches, about 60 army-turns.**

## 6. Attacking, relieving or sallying on odds that ignore the big stack next door

- **3w_13 T49, kingdom.** "Marching the Crown's 1st, the Crown's 22nd and 2 more armies to relieve Highgate (odds: likely win, 89%)": 75 fighters against 86 besiegers, with Candlewake's 226 (91 + 135) at Hollowcross, a stack the same turn's note calls "we likely lose (5%)". The 226 moved in. Kingdom went from 206 fighters to 129 and from 6 provinces to 2 by T53. This is the battle that lost the war.
- **3w_13 T18, beasts.** Sally of 48 of 57 "against the besiegers (odds: close, 62%); 2 armies stay inside": lost, 57 -> 9, capital fell T19. The same beasts had refused to attack 21 in the open for four turns (habit 3).
- Not counted: seed 8 T35 kingdom sally of 91 against 147 at "close, 55%". It lost, but Candlewake went from 175 fighters to 63; the estimate was fair.
- **2 instances, both decisive.**

## 7. Ruler with 0 kept power fights a neutral garrison on turns 1-3 and dies

- 3w_52 T1 kingdom: "Attacking the Goldmead Free Company: 100% to win", King Corvane I falls.
- 3w_52 T3 beasts: Threeways, 96%, the Ninth Fang falls.
- 3w_13 T1 beasts: Redfallow, 96%, the Ninth Fang falls.
- Battles won each time. Cost: no ruler for 2-3 turns, and the same turn's "recruit ... at ruler" order is rejected.
- Rulers with 4-5 kept power survived the same openings (seeds 3, 8, 17). **3 instances.**

## 8. One-fighter garrisons, and garrisons that march out into the army that is attacking them

- **3w_13, candlewake, T21-T44.** 11 keeps or provinces lost with a garrison of 1-3 Wickwardens (10 hp each) to kingdom raids of 200-500 hp: Gloamwood and Midfold three times each, Bramblewood, Ashgate, Hollowcross, Highgate, Ravenhold once each. Each was retaken by the 100+ stack a turn or two later. Notes: "Keeping the Candlewake's Nth in X: ... anyone takes an empty fort by walking in."
- **3w_13, both sides.** 9 "marched out and died on the ... border" events: a small garrison "pulling back" swaps places with the stack attacking it and dies in the open instead of behind walls.
- **seed 17 T9, candlewake.** 2 fighters left in Blackwood keep next to 12 (stormed at "100%").
- **seed 3 T16, candlewake.** Blackwood keep, 4 fighters plus 4 summoned, lost to a 9-fighter raid.
- **22 events.** Cheap individually; in 3w_13 it fed a province ping-pong that ran T20-T53.

## 9. Recruits never merged: a chain of 1-4 fighter armies

- 3w_13 candlewake: T11 six separate armies of 4 at Bramblewood; 37 armies on T57. Its own note: "Recruits at X form a new army at flame 2: joining ... would cool it", so partly a flame-rule choice.
- 3w_13 kingdom T18: the siege force of 47 is one 20 plus eleven armies of 1-5.
- seed 8 candlewake: 14-21 armies T14-T34. seed 3 candlewake: 13-16 armies T13-T19.
- 3w_52 kingdom: 9 field fighters in four armies of 2-3 for the whole game.
- "Massing at <rear province>: waiting for N armies to join" is still printed while the main army is already besieging (seed 8 T23, T29, T34, T35; seed 3 T17; 3w_13 T57).
- **5 factions in 4 games.** Mostly a delay; it lost no game by itself.

## 10. Notes that contradict the orders or each other

- **Note says an attack or move, no order is issued.** seed 8 T18, T19 ("Besieging Thornvale"); 3w_13 T12 ("Besieging Bramblewood ... 80%"); seed 17 T9 ("Half-Death moves to Bloodfen", and the same turn "Holding back from Bloodfen ... 5%"); seed 3 T5 ("Half-Death moves to Rivermarch"); seed 3 T5, T10, T11 ("Marching the 5th/7th with 1 Guttering Ram to the siege of Fangridge" while that army stands still).
- **Waiting for an army that is ordered away.** 3w_52 T2 "Massing at Chimehill: waiting for 1 army to join" with "the 3rd holds at the Long Vigil rather than go on to Chimehill"; seed 17 T3 "Massing at Ironspike" while the Ironspike army is sent home.
- **Two odds for one defence in one turn.** 3w_52 T11 kingdom "likely loss, 4%" and "close, 47%"; seed 3 T17 beasts "likely loss, 0%" and "close, 46%"; seed 17 T14 candlewake "33%" and "0%".
- **Stated win odds, then a loss.** 3w_13 T49 (89%), 3w_13 T57 (83%), 3w_13 T18 (62%).
- **About 16 instances.**

## 11. Gold: idle, or spent on forts about to be lost

- 3w_13 kingdom holds 84-208 gold every turn T10-T45 (income 56-75) while outnumbered 2:1 or worse; 208 on T35. I could not tell whether recruit limits per fort ("4 a turn") forced this.
- Palisades started at the front and razed half-built: seed 17 T9 candlewake (30 of 43 gold, Wildmoor, razed T11); seed 3 T8 beasts (30 of 44, Deepwood, razed T9); 3w_52 T9 kingdom (30, Hollowcross, the turn before the capital is threatened).
- **1 hoard, 3 wasted forts.**

---

## Ranking by cost

**Verified from the transcripts**

1. **Habit 1, the straggler that opens the gates.** 4 capitals lost on the turn it happened; it ended 3 of the 5 games.
2. **Habit 3, sitting at home with the bigger army.** 4 of the 5 sitters lost (kingdom seed 8, beasts seed 3, beasts 3w_13, candlewake seed 17), 3-9 idle turns each.
3. **Habit 4, wrong armies guarding the capital.** 3 capitals: beasts and kingdom in 3w_52, beasts in seed 3.
4. **Habit 6, odds that ignore the stack next door.** 2 instances, both the end of that faction's war (3w_13 T49: 77 fighters; 3w_13 T18: 48).
5. **Habit 2, siege walk-aways.** No game lost, since the walker won both, but 11 turns in seed 8 and about 30 in 3w_13.
6. **Habit 5, shuttling.** About 60 army-turns; one keep lost unrelieved (Stonegate, seed 8).
7. **Habits 7-11.** Small each: a ruler for 2-3 turns, a keep for a turn, 30 gold.

**Inferred, not verified**

- That the garrison would have stayed behind the walls without the arriving army (habit 1). This rests on the report wording and the 4-of-4 match.
- That the sitters in habit 3 would have won by attacking. It rests on the opponent's own notes ("we likely lose 10-28%", "a stronger enemy army is next to it"), not on a replay.
- That the 9 raiders would have saved Fangridge in seed 3 (a 53% battle), and that the kingdom's 9 would have saved Crownkeep in 3w_52 (22 against 21).
- That leaving the sieges was wrong. The besieger's own later results (wins at 39% and 66%) suggest its "we likely lose" figure is pessimistic, but twice it may have been right to go.
- That the kingdom's gold in 3w_13 could have been spent.

Working files: condensed transcripts and the small filter scripts are in /tmp/claude-0/s/488912433425/scratchpad/habits/tools/.
