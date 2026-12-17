# Decisions a person would never make — batch D

Games read: `pair_beasts-candlewake_28.md` (all 60 turns), `3w_41.md` (all 36 turns), `3w_21.md` (all 33 turns).
B = beasts / Thornmane Clans, C = candlewake, K = kingdom / Aurel Crown. "n fighters" = the transcript's unit counts. Quotes are the computer's own `note:` lines. "home D" / "capital D" are the transcript's distances.

Results: pair 28 = no winner after 60 turns. 3w_41 = B wins T36 (C out T21 to K, K out T36 to B). 3w_21 = C wins T33 (K out T15 to C, B out T33 to C).

---

## Why pair_beasts-candlewake_28 never finished (verified turn by turn)

1. **C stops playing the map on turn 4.** From T7 its whole army sits in its capital, the Long Vigil. It holds 2-3 provinces (income 17-27) for the rest of the game against B's 10-12 (income 70-89). It buys 5-8 Combwardens (5 gold each) every turn, so the stack grows to 205.
2. **B throws its whole field army at that stack three times, each time at odds it rated a coin flip, and is wiped out to the last fighter each time:**
   - T14: 34 fighters, note "Besieging the Long Vigil ... in the open it is close (62% by a rough guess)". All 34 lost (C 46 -> 27).
   - T23: 55 fighters, "close (54% by a rough guess)". All 55 lost (C 78 -> 39).
   - T45-T48: 121 fighters, "close (41% by a rough guess). After a long stand-off, even odds are worth a siege", then 49%, 47%, 47%. Walls go 9 -> 0, breach battle T48: all 121 lost against 202 (C 205 -> 116).
   Each time B left fighters out of the battle within 1-2 moves: T14 16 (Thornvale 5, Wildmoor 3, Greenglade 4, Ironspike 4); T23 7 at Greenglade; T48 33 at Thornvale + 4 at Greenglade + 110-146 gold unspent.
3. **C never counter-attacks.** After each wipe-out it has the numbers and B's capital Fangridge (5 moves away) is empty or nearly: T15 C 27 v B 23, Fangridge 0; T24 C 39 v B 13, Fangridge 0; T49 C 116 v B 51, Fangridge 3 (0 on T50-51). Its notes every turn: "Keeping the garrison in the Long Vigil: an enemy army at Greenglade and Thornvale is two moves away", "Guarding the Long Vigil: the Thornmane Clans' 64 units ... could stand next to it", "Not besieging Thornvale yet: in the open we likely lose (5% by a rough guess)". Its only sorties: T18 Rivermarch (neutral), T24 Highcrag/Stonegate (39 v 13, then T25 "calling off the attack", T26 back home with the note "odds as defender: likely win, 100%"), T27-28 one 16-stack to Thornvale/Stonegate, home by T30. T30 note "Breaking the stand-off: the Candlewake's 4th and the Candlewake's 14th head for Rivermarch" — the 37 fighters move Westwatch -> the Long Vigil and never leave again.
4. **Between assaults B only walks recruits to a massing point:** T15-22 Thornvale<->Highcrag, T31-39 Stonegate (9 turns, "Massing at Stonegate before pushing on to the Long Vigil: the road ahead is guarded by stronger armies"), T49-T60 Thornvale (12 turns, same note; the game ends there with B 127 v C 192).

So: one side will not leave its capital even at 3:1, the other only ever attacks that capital, head-on, when its own estimate reaches about 50%. C's cheap recruits out-grow B's (C +5..9 fighters a turn on 17-27 income; B +6..10 on 70-89), so the 50% moment keeps arriving and keeps losing. Sceptical note: C's fighters are weak (197 Combwardens = 1831 hp v B's 121 = comparable hp), so fighter counts overstate C; but in the T48 battle C lost ~89 to kill 121, and on T49 it had 113 at home against 40 at Thornvale, which makes "5% by a rough guess" not credible (inference: the rough guess seems pinned at a 5% floor whenever enemy armies are "within 1 moves").

---

## Habits

### 1. Marching the main army away from its own threatened capital (or emptying the capital) — and losing the game to it
4 instances; 3 games lost (every elimination in the two three-way games except C in 3w_41).

- **3w_21 T12-T15, K — loses the game to ONE fighter.** A single Combwarden (Candlewake's 9th) walks Midfold -> Hollowcross T12 (empty) -> Oakenshaw T13 (K's new keep, empty) -> Goldmead T14 (empty) -> Crownkeep T15 (empty): "Marching into Crownkeep: the Aurel Crown capital is undefended, and taking it wins the game." K has 47-52 fighters: 33 massed at Gloamwood since T7, the rest strung out. Every turn T9-T13 the 2-4 fresh recruits in Crownkeep are marched out to Larkhill. T14: Crownkeep holds 0, the raider is at Oakenshaw ("kingdom capital 2"), and K moves Larkhill's 2 fighters (one move from home) forward to Highgate. T15 K note: "Crownkeep is open: an enemy army at Goldmead could walk in next turn, and none of our armies can get there in time." K is out with 52 fighters, 7 provinces, 84 gold. A person keeps 3-4 fighters at home, or on T14 walks the Larkhill pair back / recruits in Crownkeep.
- **3w_41 T34-T36, K — main army walks away while the capital falls.** T34: K's 125 at Highgate (home 2); B's 124 at Ravenhold. B goes Ravenhold -> Oakenshaw ("kingdom capital 2") -> Goldmead (1) -> Crownkeep. K's 125 go Highgate -> Gloamwood (home 3) T34 ("Scouting ... to look toward Ashgate, which is out of our sight"), Gloamwood -> Midfold (home 4) T35 — the same turn its note says "Guarding Crownkeep: the Thornmane Clans' 122 units at Oakenshaw could stand next to it after this turn and attack it next turn ... no army of ours is near enough to come back" — and Midfold -> Threeways T36: "Storming Threeways now ... (odds: likely win, 95%)" = 124 fighters against 1 Thornthrower, with "Holding Crownkeep ... (odds as defender: likely loss, 5%)" in the same order list. Crownkeep (27) falls to 120. K had 152 fighters and 117-153 gold. A person turns the 125 round on T34.
- **3w_21 T29-T33, B — same thing.** C's note T29: "Pressing the win: ... march from the Long Vigil to Chimehill, on the way to Fangridge". C's 66 go Chimehill (beasts capital 4) T29 -> Ashgate (3) T30 -> Bramblewood (2) T31 -> Redfallow (1) T32 -> Fangridge T33. B's main 50 go the other way: Threeways (home 3) -> Ravenhold T29 (kills 1 Combwarden) -> Oakenshaw T30 (kills 10) -> Hollowcross (home 4) T31-32 (siege and breach against 1 Combwarden) -> Highgate (home 5) T33 ("Storming Highgate now ... 95%" = 52 v 2). Meanwhile "Breaking the stand-off" marches 31 fighters and then 5 more OUT of Fangridge (T29, T30), leaving 5. T32 note: "Guarding Fangridge: the Candlewake's 67 units at Bramblewood could stand next to it ... no army of ours is near enough to come back". T33: "Holding Fangridge ... (odds as defender: likely loss, 5%)". Fangridge (13) falls to 61. B had 70 fighters and 101-155 gold.
- **3w_41 T26-T27, K — king alone in the capital.** "Breaking the stand-off ... 57 units march out of Crownkeep" to Goldmead; T27 Crownkeep holds only the newly crowned king (1 fighter), with B's 5 at Highgate and 1 at Oakenshaw two moves away; then the king walks out too. Garrison T28-29: 5. B did not exploit it, so no cost.

### 2. Sitting in the capital with the whole army ("Keeping the garrison ... an enemy army is two/three moves away") while the map is lost
4 instances; decides the pair game (no result) and costs 5-13 turns elsewhere.

- **pair 28, C, T4-T60.** See above. T7: 12 fighters at home, B's nearest stack is 5 at Stonegate; C never contests Stonegate (lost T6), Highcrag (walked out T6, lost T9), Westwatch (lost T40). Income 17-27 v 70-89 for 50 turns.
- **3w_41, B, T3-T8.** Whole army (9, 13, 16, 18, 21 fighters) in Fangridge: "Keeping the garrison in Fangridge: an enemy army at Ashgate and Oakenshaw is three moves away". Meanwhile 1 K fighter walks into Ravenhold (T4), 3 C fighters into Threeways (T4) and Bramblewood (T5), unopposed. B drops 6 -> 3 provinces. T9 "Breaking the stand-off: what we have built up ... is worth 12 turns of our income". (B still won the game, so the cost was tempo only.)
- **3w_21, C, T7-T19.** Whole army in the Long Vigil for 13 turns (5 -> 100 fighters). T16-T19, after K is out and C has 74-110 v B's 50-60, it still sits ("Keeping the garrison in the Long Vigil: an enemy army at Bramblewood and Midfold is three moves away") while B's 36 walk through seven empty ex-Kingdom provinces (B 5 -> 12 provinces). A person sends half the stack to take them first.
- **3w_21, K, T3-T5.** After the king dies K pulls every army back into Crownkeep ("Massing at Crownkeep: waiting for 3 armies to join before pushing on to Fangridge"); no expansion for 3 turns.
- Note on the same rule in three-way games: C's "Guarding the Long Vigil: the Thornmane Clans' 56 units at Ashgate and Gloamwood" (3w_41 T14; same wording 3w_21 T8-T15) adds B's stack at Ashgate and K's stack at Gloamwood and names them as one enemy. Two rivals who are not cooperating are treated as one army.

### 3. Never following up: enemy field army gone, its capital empty or held by a handful, and nobody goes
5 instances; costs C the pair game three times over, costs K the 3w_41 game.

- **pair 28 T15, C:** 27 v B's 23 (after B lost 34); Fangridge has 0 fighters. C moves 4 fighters to Westwatch.
- **pair 28 T24-T26, C:** 39 v 13; Fangridge 0 (T24), 1 (T26), 2 (T27). C's 38 take Highcrag T24 ("beasts capital 4"), then T25 "calling off the attack" to cover the Long Vigil against "20 units", T26 back home although its own note says "odds as defender: likely win, 100%".
- **pair 28 T49-T51, C:** 116 v 51 after killing 121; Fangridge 3, then 0. C's only move: 3 fighters Highcrag -> the Long Vigil. "Not besieging Thornvale yet: in the open we likely lose (5% by a rough guess)" with 113 at home v 40 at Thornvale.
- **3w_41 T25, K:** main army 61 at Bramblewood, "beasts capital 2". Fangridge holds 5; B's main 56 is at Gloamwood, 5 moves from home. B's own note that turn: "Guarding Fangridge: the Aurel Crown's 66 units at Bramblewood could stand next to it ... no army of ours is near enough to come back". K orders Bramblewood -> Threeways (away), then Hollowcross, and never goes near Fangridge again. B wins the game 11 turns later. (K had just killed 7 Thornthrowers in one round with this army.)
- **3w_41 T19-T21, C:** 11-18 fighters at Chimehill beside Ashgate keep held by ONE B fighter (B's main 47-50 is at Redfallow / Fangridge / Grimtor). T19 "Not besieging Ashgate yet: in the open we likely lose (5% by a rough guess)"; T20 "Storming Ashgate now ... (odds: likely win, 96%, 23 of 24 test battles)" — no move ordered; T21 "(34% by a rough guess)". Sceptical: K's 75 at Gloamwood really did threaten the Long Vigil, so holding Chimehill to cover was defensible; but the 14 that stayed at Chimehill on T21 did not join the capital's defence either.
- Not counted: 3w_21 T25, C's 8 at Grimtor ("beasts capital 1") turn away from Fangridge held by 8 behind walls of 9 — reasonable.

### 4. Betting the entire field army on a self-rated coin flip, with reinforcements left one or two moves behind
4 instances, all total wipe-outs: 312 fighters.

- **pair 28, B:** T14 (62%, 34 lost, 16 left behind), T23 (54%, 55 lost, 7 behind), T45-48 (41-49%, 121 lost, 33 at Thornvale two moves away and 130-146 gold in the bank). There is no retreat, so "close" means all or nothing. A person waits for the 33, spends the gold, or goes for C's two outlying provinces first.
- **3w_21 T22, C:** 102 fighters Paleford -> Gloamwood, "Besieging Gloamwood: its walls (3) drop to 0 in 1 turn, and in the open we likely win (69% by a rough guess)". B's 63 (1058 hp) come out and kill all 102; C drops 131 -> 38. The ruler's note the same turn: "Half-Death moves to the Long Vigil, falling back ... it can't stay with the main army safely" — the ruler logic judged the stack unsafe while the army logic called it a likely win. (B did not exploit it, so C still won.)
- For contrast, not counted: 3w_41 T21 K attacks the Long Vigil at "close (51% by a rough guess)" and wins the game-deciding battle. Same gamble, other outcome.

### 5. Stated odds that the result flatly contradicts
3 solid instances; one cost a capital, one a king, one 102 fighters.

- **3w_41 T21, C:** "Holding the Long Vigil: an enemy army at Paleford could attack next turn (odds as defender: likely win, 100%)" and "(odds if attacked there: likely win, 100%)", 88 fighters inside. K's 74 attack and win; C is out. Because of the "100%" only 4 of the 18 fighters at adjacent Chimehill were called back.
- **3w_41 T24, K:** "Sallying out of Gloamwood with the relief from Paleford (odds: likely win, 100%, 24 of 24 test battles)" — relief is 2 fighters, garrison 5 + king, besiegers 3. The same turn's note: "the Thornmane Clans' 68 units at Highgate" (adjacent). B's 56 arrive; garrison and king destroyed. The test battles evidently ignored the adjacent stack (inference).
- **3w_21 T22, C:** "we likely win (69% by a rough guess)" -> 102 of 102 lost (above).
- Softer: pair 28 C's defender estimate for the same stand-off swings "likely loss, 22%" (T13) -> "close, 63%" (T14) -> "likely loss, 15%" (T16) -> "likely win, 72%" (T17) -> "likely loss, 16%" (T22) -> "close, 46%" (T23); it won all three battles without losing the capital. And "5% by a rough guess" appears as the answer for almost every "Not besieging X yet", including 113 v 40 (pair T49) and 11 v 1 (3w_41 T19).
- Not counted (ordinary variance): 3w_21 T5 C attacks Threeways Wildkin with 3 at "75% to win" and loses all 3.

### 6. Walking back and forth between the same two provinces / mutual evasion
7 stretches, roughly 45 army-turns of the main stacks.

- **pair 28, B, T12-T23:** Highcrag -> Thornvale T12 ("Pulling back from Highcrag to Thornvale: a stronger enemy army is next to it"), -> Highcrag T13, attack T14; -> Highcrag T16, -> Thornvale T17; -> Highcrag T19, -> Thornvale T20; -> Highcrag T21, attack T23. Then Stonegate -> Westwatch T40, -> Stonegate T42, -> Westwatch T43, siege T45.
- **3w_41 T9-T20, K main (14-75 fighters):** Gloamwood -> Paleford T9, back T10, -> Paleford T11, -> Gloamwood T13, -> Highgate T15, -> Gloamwood T16, -> Paleford T17, -> Gloamwood T19, -> Paleford T20. **C main (14-72):** Long Vigil -> Paleford T10, back T11, -> Paleford T14 ("Breaking the stand-off ... 55 units march out"), back T15, -> Chimehill T16, back T18. **B main:** Ashgate -> Chimehill T15, -> Ashgate T16, -> Bramblewood T17, -> Redfallow T18, -> Fangridge T19. Paleford changes hands unopposed T9 (K), T10 (C), T11 (K), T14 (C), T17 (K). No battle between main armies T9-T20: each advances into the province the other just left.
- **3w_41 T22-T36, K and B main armies (60-125 each)** never meet. Each only kills garrisons: K 63 v 5 (Ashgate T23), 61 v 7 (Bramblewood T24), 125 v 3 (Highgate T33), 124 v 1 (Threeways T36); B 56 v 6 (Gloamwood T24), 56 v 5 (Long Vigil T26), 124 v 8 (Ravenhold T33), 120 v 18 (Oakenshaw T34). T30 they swap provinces in one turn.
- **3w_21 T3-T6, B ruler stack:** Bramblewood -> Redfallow -> Fangridge -> Redfallow -> Bramblewood; 4 provinces from T3 to T7.
- **3w_41 T4-T9, C ruler alone (army of 1):** Midfold -> Ashgate -> Chimehill -> Long Vigil -> Chimehill -> Ashgate -> Bramblewood, each turn "to rejoin the main army at" the Long Vigil / Paleford / Paleford / Bramblewood / Bramblewood: the target moves before he arrives. Same in 3w_21 T3-T6 (Ashgate -> Chimehill -> Long Vigil -> Paleford -> Long Vigil).
- **3w_21, C single fighters:** posted to Chimehill / Paleford, "Pulling back ... a stronger enemy army is next to it" on T8, T12, T15, T18, T21, then sent out again.
- **3w_41 T23-T34, K capital garrison:** 20 Crownkeep -> Larkhill T23; 41 Larkhill -> Crownkeep T24; 57 Crownkeep -> Goldmead T26; 18 out and 13 in T31; 15 out T33; 15 back T34.

### 7. Leaving one or two fighters "keeping" a fort against a stack that is about to arrive (or emptying a fort it just paid for)
14 small garrisons killed (63 fighters), plus 3 forts handed over empty.

- Token garrisons: pair T6 C 1 Lamplighter in Stonegate v 5 ("Keeping the Candlewake's 1st in Stonegate ... anyone takes an empty fort by walking in"; killed). 3w_41: C T10 Bramblewood 1 v 23 (the other 10 and the ruler "Pulling back"); C T14 Ravenhold 1 v 10; C T15 Oakenshaw 2 v 9; B T23 Ashgate 5 v 63; B T24 Bramblewood 7 v 61; K T26 the Long Vigil 5 v 56; K T33 Ravenhold 8 v 124; K T34 Oakenshaw 18 v 120. 3w_21: C T7 Ashgate 1 v 11; C T29 Ravenhold 1 v 50; C T30 Oakenshaw 10 v 49 (47 others "Pulling back from Oakenshaw to Hollowcross"); C T32 Hollowcross 1 v 53 ("Holding the breach at Hollowcross ... the garrison keeps its cover inside"); C T33 Highgate 2 v 52. A person either holds with the stack or leaves with everybody.
- Emptied: 3w_21 T6 C orders "fortify gloamwood" (30 of its 43 gold) and the same turn moves the only fighter there to Paleford; T7 K's 14 walk in and raze the half-built palisade. 3w_21 T13 K's brand-new Oakenshaw keep is empty and taken by 1 fighter. 3w_41 T6/T12 K walks its single fighter out of Ravenhold keep, then out of Oakenshaw (keep under construction); both taken by 1-fighter armies.

### 8. Starting a siege and walking away the next turn
4 instances; walls repair, a turn or two wasted each.

- pair 28 T10-T11, B: siege of the Long Vigil with 12 (walls 9 -> 6); T11 "Leaving the siege of the Long Vigil for Highcrag: in the open we likely lose (0 of 24 test battles)". The garrison was 30 when it marched in (24 on the board at T10 start plus recruits).
- 3w_41 T29-T30, K: siege of Highgate with 13 (walls 6 -> 4); T30 "Leaving the siege of Highgate for Larkhill ... (0 of 24 test battles)".
- 3w_21 T25-T26, B: siege of the Long Vigil with 24 v 49 inside ("close (51%)"); T26 "Leaving the siege ... (25% by a rough guess)".
- 3w_21 T27-T28, B: siege of Ravenhold with 18 (walls 6 -> 3); T28 "Leaving the siege of Ravenhold for Threeways ... (the walls fall this turn)".
- Not counted: 3w_41 T23-T24 B's 3-fighter siege of Gloamwood "left" as the 56-stack arrived and stormed it.

### 9. Notes that announce a move the orders do not contain
8 instances (the transcript shows only that note and orders disagree; whether a later planning step overrode the note is inference).

- 3w_41 T10 B "Breaking the stand-off ... the Clans' 5th (2 units) marches out of Fangridge against ... Bramblewood" — no move from Fangridge. T15 B "the Clans' 7th (7 units) marches out of Fangridge against an army of Aurel Crown at Ravenhold" — stays.
- 3w_41 T20 C "Storming Ashgate now ... 96%" — no move.
- 3w_41 T27, T28, T29 K "Storming Oakenshaw now: over walls of 6 (odds: likely win, 95%)" — K's 61 at Hollowcross and 58 at Goldmead, both adjacent to Oakenshaw keep held by ONE B fighter, sit three turns; they move on T30. In those three turns B gathers 56 + 24 + 21 = 101 at Ashgate.
- pair 28 T30 C "Breaking the stand-off: ... head for Rivermarch, which the Thornmane Clans left unguarded" — the 37 go to the Long Vigil and stay.
- 3w_41 T17 C "Besieging Ashgate ... we likely win (69% by a rough guess)" — 72 fighters hold at Chimehill, go home T18.

### 10. Rulers thrown away
5 instances.

- K's king dies on turn 2 in both three-way games, leading 4-5 fighters against Oakenshaw Wildkin at "83% to win" (3w_41) and "92% to win" (3w_21). No ruler T3-T4; in 3w_21 K then retreats to its capital (habit 2).
- 3w_41 T21-T24: K's king "falling back toward Crownkeep" stops at Gloamwood with 2 fighters, B's 59 one or two moves away. T23 own note: "holds at Gloamwood ... (odds if attacked there: likely loss, 5%)" — and holds. Killed T24 (habit 5).
- 3w_21 T31: B's second stack (37, with the ruler) moves Ravenhold -> Bramblewood, the province C's 66 are also entering; all 37 and the ruler lost. No odds note; C's stack was 2 moves away at Ashgate the turn before, so possibly unseen — not counted as a blunder with confidence.
- C's ruler walking alone for 5-6 turns (habit 6) — exposed, never punished.
- Not counted: B's ruler steps back before each assault in pair 28 ("it can't stay with the main army safely") — sensible.

### 11. Gold left idle
- pair 28, B: 75-146 gold in the bank every turn from T8 to T60 on income 65-89 (e.g. 130, 138, 146 on T46-48 while the decisive siege ran at 47%).
- 3w_41, K: 67-153 from T10 to the end on income 39-90; 146 and 153 on T34-35 with the capital two moves from B's 120.
- 3w_21, B: 155 and 152 on T31-32 with Fangridge holding 5.
- Caveat: forts recruit a limited number per turn ("takes recruits ... 4 a turn"), so some of this may be capped rather than chosen; the transcripts do not show the cap at capitals. C, by contrast, spends down to 25-40 every turn.

### 12. Small things
- Bloodrot (15 gold) cast on Highcrag where C has 1-2 fighters: pair 28 T33, T36, T39, T46 — "the strongest enemy stack we can see is at Highcrag".
- B and K never merge: pair 28 T60 B's Thornvale stack is 37 separate armies (1R+25+4+2+4+1+4+2+...), 20-25 move orders a turn. C merges ("Gathering the host"). Harmless to the result, unreadable for a person.
- Three-way targeting: in both three-way games K and B both "mass ... before pushing on to the Long Vigil" for 7-12 turns (3w_21 T7-T15, 3w_41 T9-T20) and neither attacks; the leader (K, income 57-90 in 3w_41) is left alone by B until T19. Weak evidence — C sits between them on this map.

---

## Ranking by cost to the side that had the habit

Verified from the transcripts:
1. **Habit 1 — main army marches away / capital emptied.** Three games lost outright: K in 3w_21 (T15, to one fighter, with 52 fighters alive), K in 3w_41 (T36, with 152), B in 3w_21 (T33, with 70). In all three the loser's own note names the threat one turn before the fall.
2. **Habits 2 + 3 — never leaving the capital, never following up.** The whole unfinished pair game: C had 2:1 to 3:1 on T24-26 and T49-51 with Fangridge empty and did nothing; 60 turns, no result. K in 3w_41 turned away from Fangridge (5 defenders) on T25 and lost the game 11 turns later. B in 3w_41 gave away half its provinces T3-T8.
3. **Habit 4 — all-in at a coin flip with reinforcements behind.** 312 fighters lost in four battles (B 210 in pair 28, C 102 in 3w_21); in pair 28 it is the other half of why the game cannot end.
4. **Habit 5 — wrong odds.** C eliminated in 3w_41 on a "100%" defence; K's king and garrison lost on a "100%, 24 of 24" sally.
5. **Habit 6 — shuffling / mutual evasion.** About 12 turns of all three main armies in 3w_41 (T9-T20), 12 turns of B in pair 28 (T12-T23), 15 turns of K and B avoiding each other in 3w_41 (T22-T36).
6. **Habit 7 — token garrisons.** 63 fighters and 3 forts, never decisive.
7. **Habit 8 — abandoned sieges.** 4 times, 1-2 turns each.
8. **Habits 9-12.** K's three idle turns beside a 1-fighter keep (3w_41 T27-29) let B double its stack; the rest is tempo and gold.

Inferred, not proven by the transcripts:
- That C would have won pair 28 by marching on Fangridge on T24 or T49 (5 moves; B recruits 6-10 a turn at forts along the way, walls 9). A person would still have gone, or at least retaken Highcrag, Westwatch, Stonegate and Rivermarch for income.
- That K's 61 would have taken Fangridge in 3w_41 T25-27 (5 defenders on T25, 13 on T26, 21 on T27).
- That B wins the T48 breach battle in pair 28 with the 33 from Thornvale and the banked gold (its own estimate was 47% without them).
- That the "5% by a rough guess" figure is a floor, not a calculation, and that the "100%" test battles leave out enemy stacks one move away.
- That idle gold is a choice and not a recruit cap.
- That notes without matching orders (habit 9) are an earlier plan overridden later in the same turn.
