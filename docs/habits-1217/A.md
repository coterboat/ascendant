# Habits A: decisions a person would never make

Games read: `3w_9.md` (candlewake won T49), `pair_kingdom-candlewake_6.md` (candlewake won T27), `3w_27.md` (draw T16), `pair_candlewake-beasts_14.md` (beasts won T13), `pair_kingdom-beasts_4.md` (kingdom won T12).

Coverage: the four shorter games were read in full, every turn. `3w_9` (49 turns) was read through extracts: every siege, storm, sally and capital event; every battle between factions; turns 11-31, 34-42 and 46-49 in a compact view (armies of 5+ fighters with their orders and notes); beasts' orders on turns 3-10; kingdom's orders on turns 40-45. Turns 1-2 and 32-33 were seen only through the event extracts.

Transcript lines are cut at about 230 characters, so most battle lines lose their casualty figures. Where I give losses, I took them from the fighter counts on the next turn's board.

The board "gold" figure is before that turn's spending. I checked the recruit notes: every faction spent nearly all its gold every turn. I saw no hoarding.

---

## H1. Walking a small army into its own threatened capital, which pulls the whole garrison out from behind the walls

When an enemy stack is next to the capital, the computer recalls whatever is nearby. The turn report then says the battle was fought "outside the walls, as an army arrived and the garrison came out to fight beside it". The walls (9 in every case) played no part and the whole garrison was staked on one open battle.

The note it writes says the opposite of what happens: "meeting them outside the walls if they attack, with the garrison inside behind them". I checked the rule text in the repository (read only): `rules/auto_battle_resolver.gd:2657` says every arrival at its own walled, garrisoned fort with an enemy there is fought this way, and `ai/ai_player.gd:746` is where the note is written.

| File, turn | Faction | Army that walked in | Garrison dragged out | Its own stated odds | Result |
|---|---|---|---|---|---|
| `pair_kingdom-beasts_4` T12 | beasts | 1 War Bear, sent out to Bloodfen on T11 ("Pulling back from Fangridge to Bloodfen: a stronger enemy army is next to it") and brought back on T12 | 30 fighters and the ruler | "odds as defender: likely loss, 0%" | Garrison destroyed by 24 attackers, ruler dead, game lost |
| `3w_27` T11 | candlewake | candlewake-7, 6 fighters, from Paleford | ruler + 7 + 5 | "likely loss, 17%" | 19 lost to 18 attackers, ruler dead, eliminated |
| `3w_27` T16 | beasts | the ruler alone, from Redfallow: "to rejoin the main army at Fangridge (odds if attacked there: likely win, 92%)" | 26 fighters | "Holding Fangridge ... likely win, 79%" | Garrison destroyed by 35, capital lost on the turn beasts took Crownkeep: a draw instead of a win |
| `3w_9` T42 | beasts | beasts-10, 8 fighters, from Redfallow | 28 fighters | "likely loss, 0%" | Capital lost to 106; beasts eliminated holding 109 fighters |
| `3w_9` T49 | kingdom | kingdom-19, 5 fighters, from Larkhill | 44 fighters and the ruler | "close, 39%" | Capital lost to 126; game over |
| `3w_9` T31 | candlewake | 5 armies recalled | about 27 | "likely loss, 12%" | Won (the attacker was only 17 kingdom units), so it cost nothing here |

Instances: 6, in 3 of the 5 games. Five of the eight capital falls I read came in exactly this battle.

What a person would do: at stated odds of 0-39%, keep the reinforcement out and make the attacker come over walls of 9 or sit through a siege of 2-3 turns. In `3w_27` T16 one more turn behind the walls would have won beasts the game outright.

Verified: the six battles, the notes, the rule comment. Inferred: that the garrison would have done better inside. In `3w_27` T11 and `3w_9` T42 the attacker had also ordered a storm, so there would have been a fight over the walls rather than no fight.

## H2. Starting a siege and walking away the turn the walls are due to fall, then doing it again

On arrival the note says "close" (41-64%). One or two turns later it says "Leaving the siege ... we likely lose (17-36%) ... (the walls fall this turn)". The walls then repair by 3 a turn and the same army comes back.

- **`pair_kingdom-candlewake_6`, candlewake at Crownkeep** (kingdom penned in with 2 provinces; candlewake's notes say "3.3 times the strength"):
  - T14 siege with 47 against 33 (walls 9 to 4), T15 leave at "17%".
  - T16 siege with 74 against 37, T17 leave at "24%".
  - T18 siege with 99 against 41 (walls to 0), T19 leave at "27%".
  - T20 siege with 129 against 45 (walls to 0), T21 leave at "33%".
  - T22 siege with 159 against 49, and on T23 it stays: "Fighting through the breach ... (37%)". The whole host of about 160 is destroyed; kingdom goes from 49 to 20.
  - T25 siege with 46 against 27, T26 leave at "21%".
  - T27 storm over walls of 6 with 81 against 27 at "close, 54%": wins.
  - Why the odds collapse each time: the besieging host drops to flame 0 and "is guttering: its regulars lost 55-124 hp" every turn it stands there. The arrival estimate does not allow for that.
- **`3w_9`, kingdom at Fangridge**, the same 27 troops each time against 34-44 defenders:
  - T17 siege "close (55%)", T19 leave "42% ... (the walls fall this turn)".
  - T20 siege "56%", T21 leave "36%".
  - T22 siege "44%. After a long stand-off, even odds are worth a siege", T23 leave "27%".
  - Meanwhile 24-42 other kingdom fighters stood in Crownkeep and kingdom fell from 7 provinces to 3 (it had 10 on T14).
- **`3w_9`, candlewake at Crownkeep**: T24 siege with 65 troops at "42%", T25 leave at "18%".
- **`3w_27`, kingdom at Bramblewood**: T15 siege of a keep with 6 troops ("close (11 of 24 test battles)"), T16 leave ("0 of 24 test battles") because 6 relief units arrived.

Instances: 10 walk-aways (5 + 3 + 1 + 1) in 3 games.

What a person would do: storm on arrival, which is what finally worked on T27 (its own note: "a siege camp is no harbour, and every turn of waiting burns the flame down"), or not go until the numbers are there. In `3w_9` that means bringing the Crownkeep stack.

Verified: every date, size and quote. Inferred: that an early storm would have won. The T27 storm at 54% is the only data point.

## H3. Leaving the capital empty or nearly empty with an enemy stack walking at it, even while the note says the defence is lost

- **`3w_27`, kingdom.** On T12 the whole garrison (24 + 5 + ruler) leaves Crownkeep. Crownkeep stands empty on T13, T14 and T15 while beasts' 12 fighters walk Paleford, Gloamwood, Highgate, Larkhill (4, 3, 2, 1 moves away). T15 note: "Guarding Crownkeep: the Thornmane Clans' 13 units at Highgate ... (rough odds as defender: likely loss, 2%)". T16 note: "Holding Crownkeep ... likely loss, 5%". It still sends all 35 at Fangridge. Three recruits are stormed and both capitals fall on T16: a draw. Kingdom had 45 fighters; a dozen at home wins the game.
- **`3w_27`, candlewake.** On T10 the main force of 24 marches Highgate to Larkhill (3 to 4 moves from home) to take a 6-gold province. The same turn's note: "Guarding the Long Vigil: the Thornmane Clans' 19 units at Ashgate could stand next to it ... (likely loss, 8%)". On T11 the 24 go back to Highgate ("Pulling back") and the capital falls. Candlewake had the most fighters on the board (43 against 27 and 31) and its main army never fought a rival.
- **`3w_9`, beasts.** From T37 the note reads "Guarding Fangridge: the Candlewake's 106 units ... (likely loss, 0%)". The 60-70 strong main army then goes Oakenshaw, Hollowcross, Highgate, Gloamwood, Midfold, Ashgate (3 to 5 moves from home) from T37 to T42. On the way it "storms" Gloamwood and Midfold ("called off: nobody was left inside the walls") and beats a 1-hp Wickwarden at Ashgate with 60 fighters on the turn Fangridge falls. The T39 and T41 notes say "Covering Fangridge" while the army ends the turn 4 moves away.
- **`3w_9`, kingdom.** On T48 all 96 fighters are at Larkhill, 1 move from home. It splits: 41 go home, 48 storm Highgate (8 defenders). On T49, with "the Candlewake's 131 units at Goldmead" next to Crownkeep and "odds as defender: close, 39%", the 39-strong army marches further off to storm Gloamwood (6 defenders).

Instances: 4 in 2 games, and each decided an elimination.

Sceptical note on `3w_9` T48: candlewake's 127 were at Oakenshaw, 2 moves from Crownkeep, and kingdom's note that turn mentions only "7 units at Goldmead". The big stack may have been out of sight. By T49 it was seen, and from Highgate the 48 could not have got home in one move anyway. In `3w_27` I cannot show kingdom saw the beasts stack before T15.

## H4. Turtling: the whole army sits in the capital for the rest of the game while provinces go "unopposed"

The note is "Keeping the garrison in X: an enemy army at Y is two/three moves away" whatever the size of that army, or just "holds at X, with the main army".

- **`pair_kingdom-beasts_4`, beasts:** in Fangridge T3 to T12, growing from 8 to 32 fighters. On T4 the "enemy army at Stonegate and Thornvale ... three moves away" is 2 fighters. On T7 beasts have 20 fighters at home against 12 kingdom fighters in stacks of 1, 1, 3, 3 and 4. Deepwood, Bloodfen and Ebonpeak are given up without a fight. Lost.
- **`pair_candlewake-beasts_14`, candlewake:** inside the Long Vigil T6 to T12, growing from 21 to 53 fighters on 2-3 provinces. It had more fighters than beasts every turn (26 v 20, 32 v 24, 37 v 28, 43 v 30, 49 v 37). On T5 it abandoned the Stonegate keep (walls 6) it had taken a turn earlier to "cover" a capital holding 10 against 5 enemy units (its note counts 9). Westwatch, next door, is lost unopposed on T9. Lost.
- **`pair_kingdom-candlewake_6`, kingdom:** never leaves Crownkeep from T6 to T27, 22 turns. On T6-T8 it has 10-14 fighters, the Stonegate keep 2 moves away is held by 2 candlewake fighters, and neutral Thornvale (3 defenders, 40 hp) is 2 moves away. The note each turn: "an enemy army at Stonegate is two moves away". Lost.
- **`3w_9`, beasts:** in Fangridge T4 to T25, 22 turns, falling from 5 provinces to 2. On T5-T8 it holds 13-22 fighters at home while the nearest rivals are 4 + ruler at Ravenhold and 6 + ruler at Bramblewood. After destroying kingdom's siege army on T13 (kingdom down to 22 fighters) it stays in for 12 more turns.
- **`3w_9`, kingdom:** a main stack of 70-90 fighters in or one step from Crownkeep from T30 to T48 on 2-3 provinces. It gives no move order at all on T40, T41 and T42, and on T43-T45 the note is "Keeping the garrison in Crownkeep: an enemy army at Ravenhold is three moves away".
- **`3w_27`, kingdom:** T7 to T11 in Crownkeep with 11-25 fighters. This one is partly justified: candlewake's 15-24 stood 2 moves off.

Instances: 6 long stretches, at least one in every game. Five of the six ended beaten or eliminated; the sixth (`3w_27` kingdom) drew.

What a person would do: leave a garrison sized to the threat, and use the rest to retake the provinces held by 1-2 fighters.

## H5. Big stacks avoid each other and trade empty provinces, and in three-way games the third player watches the leader win

- **`3w_9`, T24 to T48:** three stacks (kingdom 56-90, candlewake 80-106, beasts 42-70) circle for 25 turns. Between the kingdom siege army being destroyed on T13 and the two capital falls on T42 and T49, the main stacks never fought each other. The battles in between were a stack against a detachment of 9-21 (T27 Ravenhold, T31 the Long Vigil, T33 and T44 Gloamwood, T38 Highgate) or stacks of 25-100 beating garrisons of 1-8.
  - T17: 43 candlewake against 1 Iron Knight. T24: 28 kingdom against 1 Wickwarden. T35: 95 candlewake against 3 War Bears. T42: 60 beasts against a 1-hp Wickwarden.
  - Three "storms" were "called off: nobody was left inside the walls".
  - Everyone's note is "Pulling back from X to Y: a stronger enemy army is next to it" (32 times in this game) or "Not besieging X yet: we likely lose (5%)".
  - Provinces changed hands "unopposed" nearly every turn.
- **`3w_9`, kingdom on T40-T42:** 92-98 fighters in total, no move orders, while candlewake's 106 walk Oakenshaw, Ravenhold, Grimtor, Fangridge and remove beasts. Candlewake's own capital then held 20-29, with kingdom-13 (9 fighters) sitting at Paleford next to it: "Massing at Paleford before pushing on to Highgate".
- **`3w_9`, beasts on T36:** 65 at Goldmead, next to Crownkeep, while kingdom's 81 are at Larkhill. It walks back to Oakenshaw.
- **`3w_27`, T7:** kingdom and candlewake each retreat from the other on the same turn, each with the note "a stronger enemy army is next to it" (candlewake 15 at Highgate, kingdom 4 and 3 next door). Candlewake walks back in on T8.

Instances: one 25-turn stretch plus 3 separate cases.

Verified: positions, sizes, notes. Inferred: that kingdom striking the Long Vigil or relieving Fangridge on T40-42 would have changed the result. Not counted: candlewake keeping about 30 separate armies inside one stack in `3w_9`. They moved and fought together, so it cost nothing I can see.

## H6. Back-and-forth shuffles between the same two provinces

- `pair_kingdom-candlewake_6`, candlewake: 28 fighters Thornvale to Highcrag T11 ("Pressing the win"), back T12 ("Pulling back"), to Highcrag again T13. Then the siege yo-yo between Highcrag and Crownkeep, T14 to T26.
- `3w_9`, candlewake main host (about 60): Highgate to Larkhill T19, back T21, to Larkhill T22, Crownkeep T24, back T25.
- `3w_9`, kingdom siege army: Grimtor and Fangridge, three round trips T17 to T23.
- `3w_9`, beasts main army: Grimtor, Ravenhold, Grimtor, Ravenhold, T27 to T30.
- `3w_27`, kingdom: kingdom-1 goes Hollowcross, Threeways, Hollowcross, Oakenshaw; kingdom-3 goes Hollowcross, Oakenshaw, Hollowcross, Oakenshaw (T5-T7).
- `3w_27`, candlewake: Highgate, Gloamwood, Highgate (T7-T8).
- `3w_27`, beasts: 9 fighters Bramblewood, Redfallow, Bramblewood (T12-T13).
- `pair_kingdom-beasts_4`, kingdom: kingdom-5 (4 fighters) Blackwood to Stonegate T8, back T9.

Instances: 8.

## H7. The ruler walks alone as a 1-fighter army, or fights in the front rank of a tiny army

- `pair_kingdom-beasts_4` T2, beasts: ruler + 2 units (73 hp) attack the Deepwood Wildkin (56 hp), note "96% to win". Battle won, ruler killed.
- `3w_27` T3, beasts: ruler + 1 Warchief (51 hp) attack the Threeways Wildkin (40 hp), note "100% to win". Battle won, ruler killed. The province is lost unopposed two turns later.
- `pair_kingdom-candlewake_6` T3, kingdom: ruler with 0 kept power + 4 units (73 hp) attack the Stonegate Hillguard (56 hp), note "96% to win" (it said 61% a turn earlier for the same force). Lost; ruler and whole main army dead. Kingdom never recovered.
- `3w_9` T27, candlewake: the ruler Half-Death, travelling as its own 1-unit army, tries to swap provinces with 25 kingdom fighters and is destroyed alone "on the border between Hollowcross and Threeways". Its note: "to fight beside our armies there ... (likely win, 68%)".
- `3w_9` T22-T23, kingdom: the king is alone at Grimtor, next to 39-44 beasts in Fangridge, with its own note "odds if attacked there: likely loss, 5%". Not punished.
- `3w_27` T16, beasts: see H1.
- Aimless solo walks: `pair_kingdom-beasts_4`, king T7 to T12 (Rivermarch, Crownkeep, Westwatch, Stonegate, Blackwood, Ebonpeak, Blackwood). `3w_27`, beasts ruler T11 to T16 (Chimehill, Ashgate, Chimehill, Ashgate, Bramblewood, Redfallow, Fangridge), "to rejoin the main army at" a different place each turn.

Instances: 4 ruler deaths from this, 3 of them in the first 3 turns of 4 openings read, plus 3 unpunished exposures.

What a person would do: go back for the recruits before a third neutral fight with a worn-down army, and keep the ruler in the back or at home.

## H8. Odds notes that the result contradicts, or that contradict each other

- `pair_candlewake-beasts_14` T12: candlewake sallies 52 fighters against 26 besiegers, "odds: likely win, 66%". It is wiped out to the last unit; beasts lose about 12. Beasts' note for the same fight: "in the open it is close (38%)". Both sides' estimates favoured the mass of 5-gold Wickwardens.
- `pair_kingdom-candlewake_6` T3: "96% to win", lost (see H7). The same force was "61%" on T2.
- `3w_27` T16: beasts "likely win, 79%" and "92%"; kingdom "we likely win (78%)" for the same battle. Beasts lost everything.
- `3w_9` T12-T13: kingdom "we likely win (65%)", then "close (56%)"; beasts "close, 56%" for itself. Kingdom's 25 are destroyed; it falls from 43 fighters to 22.
- `3w_9` T31: kingdom besieges the Long Vigil with 17 units, "we likely win (65%)"; candlewake says "likely loss, 12%" for itself. Candlewake wins and the kingdom army is gone.
- `3w_9` T20, same turn, same battle: "King Corvane I attacks Fangridge with the main army (... likely loss, 22%)" and "Besieging Fangridge ... close (56%)".
- `pair_kingdom-beasts_4`: beasts T11 "odds as defender: likely win, 96%", T12 "likely loss, 0%". The T11 figure left out 9 kingdom units one move further back.
- `3w_9`: kingdom T48 "likely win, 95%", T49 "close, 39%", then lost.
- Notes that say a move happened when none was ordered: `pair_kingdom-candlewake_6` T2 "King Corvane I moves to Stonegate, with the main army" (no move order); `3w_27` T8, T9, T10 "Scouting: the Crown's 3rd (2 units) goes to Ravenhold" (no move order, next line "Holding back from Ravenhold ... 63%").
- `3w_9`, beasts T10-T16: "the Candlewake's 48 units at Bramblewood and Ravenhold". The Ravenhold army was kingdom's.

Instances: 6 battles where a stated 56-96% lost, 2 one-turn swings, 1 same-turn contradiction, 4 notes with no matching order.

Where the note was right, and so not counted: `pair_kingdom-candlewake_6` T23 (37%, lost) and T27 (54%, won); `3w_27` kingdom 78%; the many 95-100% notes against 1-8 defenders.

## H9. "Massing" and attacking piecemeal

- `3w_9` T12, kingdom: sends 25 troops to besiege Fangridge (36 defenders) while kingdom-8 (5, then 9) stands 2 moves back at Ravenhold under the note "Massing at Ravenhold before pushing on to Fangridge". The 25 are destroyed next turn.
- `3w_9`, candlewake: 6 + ruler stand at Bramblewood T4 to T13 with "Massing at Bramblewood before pushing on to Fangridge". Ten idle turns.
- `pair_candlewake-beasts_14`, candlewake: 5 fighters idle at Westwatch on T2-T3 "waiting for 1 army to join before pushing on to Fangridge", while beasts go from 3 provinces to 8.
- `3w_27`, candlewake: idle on T2 for the same reason.

Instances: 4. The marker note "Massing at" appears 32 times in `3w_9`, 13 in `pair_kingdom-candlewake_6`, 8 in `pair_candlewake-beasts_14`, 6 in `3w_27` and 5 in `pair_kingdom-beasts_4`.

---

## Ranking by cost to the side that had the habit

1. **H1, recall into the capital drags the garrison out.** Verified: present in 5 of 8 capital falls. It turned a win into a draw for beasts (`3w_27` T16) and was the final blow in `pair_kingdom-beasts_4`, `3w_27` (candlewake) and `3w_9` (beasts T42, kingdom T49). Inferred: how many of those the walls would have saved.
2. **H3, capital left empty or marched away from while the note says "likely loss".** Verified: decided both eliminations in `3w_9` and two of the three in `3w_27`, including kingdom's draw instead of a win. H1 and H3 usually occur on the same turn.
3. **H4, turtling.** Verified: the loser in all three two-player games turtled (`pair_kingdom-beasts_4` beasts, `pair_candlewake-beasts_14` candlewake, `pair_kingdom-candlewake_6` kingdom), and beasts and kingdom did in `3w_9`; 10 to 22 turns each. Inferred: that going out would have won. In `pair_candlewake-beasts_14` the turtle's units lost 52 against 26 in the open, so numbers alone were not enough there.
4. **H2, siege yo-yo.** Verified: 13 turns (T14-T27) and about 160 fighters wasted by the eventual winner of `pair_kingdom-candlewake_6`; 7 turns and 4 provinces for kingdom in `3w_9`. It lost no game by itself but it is the largest waste of turns I saw.
5. **H5, stacks avoiding each other and the third player sitting out.** Verified: 25 turns of `3w_9` with no battle between the main stacks; kingdom idle on T40-T42 while the leader removed beasts. Inferred: that intervention would have changed the winner.
6. **H8, wrong odds.** Verified: 6 lost battles entered at a stated 56-96%. The most costly were the 96% that killed kingdom's ruler and army on T3 of `pair_kingdom-candlewake_6`, the 66% sally that ended `pair_candlewake-beasts_14`, and the 65% siege that halved kingdom in `3w_9`. This sits under H1, H2 and H7 as a cause rather than being a separate decision.
7. **H7, ruler exposed.** Verified: 4 ruler deaths; one (`pair_kingdom-candlewake_6` T3) effectively lost the game on turn 3. The other three cost kept power and 2 turns without a ruler.
8. **H9, massing and piecemeal attack.** Verified: one destroyed army (`3w_9` T13) and about 14 idle army-turns.
9. **H6, shuffles.** Verified: 8 cases, mostly a symptom of H2 and H5. Low cost by itself.

## Looked for and not found, or not counted

- Hoarding gold: not seen.
- Recruits piling up as 1-3 fighter armies that never move: not seen as a cost. Candlewake recruits walk forward in packets of 1-9 and merge on arrival (army ids reach 74-78). Beasts keep many 1-fighter armies, but they move with the main stack.
- Ignoring an undefended rival capital: not seen. Crownkeep stood empty in `3w_27` and beasts walked straight to it.
- Refusing fights at overwhelming odds: not seen as such. The refusals I saw came with stated odds of 5-42%. The problem is the estimate (H8) and the retreat reflex (H5).
- `pair_kingdom-beasts_4`, kingdom: bought a siege ram on T4 that wandered for 7 turns and was never used. Trivial; kingdom won.
- `pair_candlewake-beasts_14` T4, candlewake's 3 fighters retreating from 5 at Thornvale, and `3w_27` T16, kingdom's 6 leaving Bramblewood when 6 relief units arrived: reasonable on the numbers. The Bramblewood case is counted under H2 only for starting the siege at 11 of 24.
