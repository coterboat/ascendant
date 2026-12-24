# Cloud run 2026-12-23/24: how the computer plays each faction (lane COMPUTER PLAYER)

Branch `claude/ascendant-ai-1223`, from `claude/ascendant-play-1222` 558776e. Only the computer's play changes; no rule, price or table.

## For Alex

1. **The Candlewake's hunt for land was tried and taken out.** It looked like 19% to 33% of games at first. On 60 small lands nobody had played it
   gave 12, then 15 wins, and the Clans went to 47%. Over 294 games a side: 23%, then 29%, with the Crown pushed under its range on Noonfork.
2. **A garrison that comes out is being measured now** ("The computer that sat at home"). It is on in this branch. In the full check it gave more fighting and moved no
   win rate by more than four points ("The full check").
3. **The Clans do not stop taking land, as we thought. They lose it as fast as they take it.** The fixes tried (the table below) did not slow that.
4. **One idea was thrown out for the reason you gave.** Leaving forts that can't be held cut battles between rivals from 11.4 to 7.2 a game.

5. **A rules question for you: what should the Clans leave behind them?** On turns 11 to 18 they take 6.2 provinces per 10 turns and
   lose 6.4 (the Crown loses 3.6), and nothing tried in the computer's play slowed it. About six in ten of the provinces they lose are
   open land with no fort. So it may need a rule. Nothing here is built or measured:
   - (a) **raze and move on**: they gain something from land as they leave it, so losing it matters less. My pick, because it fits a people
     paid for fighting (The Pack Feeds) and adds no sitting still;
   - (b) a hold bonus on land they have just taken. Few of the provinces they lose were fresh, though: 22% had been held 3 turns or fewer;
   - (c) cheap garrisons. The most defensive of the three, so the likeliest to make games quieter.

   They are not losing overall: 21 of 60 (35%) on medium lands without the hunt. The question is whether they feel right, more than whether they win.

6. **A second rules question: should the Candlewake get more time on generated lands?** There they win 30 of 168 games (18%; Crown 74,
   Clans 56, 7 unfinished), and nothing tried in the computer's play fixed it. Where those games go:
   - **The clock beats them more often than an enemy does.** In 73 a rival won by land with the Candlewake still standing. In 59 they
     lost their capital (34 to the Crown, 25 to the Clans). Their own wins come late: turn 35 (median), against 26 for the other two.
   - **They do not start further from land.** By turn 5 they have taken 3.8 free provinces a game (Crown 3.3, Clans 5.1).
   - **They have the army and do not turn it into land.** On turns 19 to 26 theirs is worth 894 gold in the field (Crown 864, Clans 730), but
     13% of it marches at rivals (Crown 19%, Clans 21%), and they lose 7.0 provinces per 10 turns while taking 5.1 from rivals.
   - **It is spread out.** It stands in 5.4 places (Crown 4.0, Clans 3.9). They fight 4.1 battles a game badly outnumbered (Crown 2.7,
     Clans 3.2), mostly small garrisons in forts.

   Ideas, none built or measured: (a) **a slower land win on generated lands**, a larger share or more turns to hold it. My pick, because it goes at
   the 73 games lost to the clock. It makes games longer, and would help anyone who grows late; (b) a Candlewake reward for land that pays from
   the start, not only once they have gathered; (c) make them need fewer fort garrisons. The computer may also just gather badly: a person playing
   them may not have this problem, so ask someone who has before changing a rule. One gathered host was tried after this was written and won no more games.
   - **Why the gathered host did not do it (the open cause):** it takes what is next to it (43 of 52 times), but mostly it never gets next to a rival. The two
     biggest reasons: the strongest stack sits at home as the capital's garrison, or the host backs off because a stronger army is next door. See "Why the host stands
     still".

7. **Is this how a keep should fall?** A keep held only by summoned Snuffed is taken "unopposed" the turn after they fade, with the siege around it
   already begun. The rules do it on purpose; a player may not see why.

8. **The Candlewake's band gathering landed with the sortie, and now that it has been measured alone it earns nothing. My pick: turn it off.** Small armies with
   no leader join a led one, and a commander in a small army crosses to the biggest army without one (the commanders lane's rule). It hurts nobody beyond
   luck: over 480 games a side the Candlewake win 24% without it and 25% with it. But it buys nothing either, and quiet late turns lean the wrong way,
   48% to 49% on the maps and 58% to 60% in duels (both right at the edge of luck). See "Band gathering by itself". It is still on.

**The two switches, both in `ai/ai_player.gd`; set one to `false` to undo that change:** `AIPlayer.sorties` (the garrison steps out; bench `ASCENDANT_SORTIE=off`) and
`AIPlayer.sweep_bands` (band gathering and leader-to-host together; bench `ASCENDANT_SWEEP=0`).

## The Candlewake's hunt for land: what was measured before it was removed

Games of three, computer at Normal, hired commanders on, Standard pace, land win on. "Off" is this branch without the hunt.

Wins, Crown / Clans / Candlewake, the same seeds on both sides:

| where | games a side | off | hunt | rival battles a game, off then hunt |
|---|---|---|---|---|
| Noonfork | 60 | 24 / 18 / 18 | 13 / 25 / 21 | 7.8, 9.4 (mean) |
| Highnoon | 30 | 37 / 27 / 33% | 43 / 20 / 33% | 7.5, 12.5 (median) |
| Longmarch | 30 | 30 / 27 / 40% | 50 / 23 / 20% | 5, 6 (median) |
| Broadmead | 30 | 43 / 40 / 13% | 30 / 37 / 30% | 11.5, 10 (median) |
| medium generated | 60 | 27 / 21 / 10 | 22 / 23 / 12 | 11.8, 12.9 (mean) |
| small generated | 24 | 10 / 9 / 3 | 4 / 9 / 11 | 7.8, 9.8 (mean) |
| small generated, unused seeds | 60 | 26 / 19 / 12 | 17 / 28 / 15 | 10.3, 9.6 (mean) |

- **CHECK (4 fixed maps, 30 games each, on 4bb2b55), pooled:** off 37 / 32 / 28%, hunt 35 / 30 / 32%. Both are inside 25 to 42%, so on the
  fixed maps the hunt fixes nothing that was broken. Battles: median 7, then 9. Quiet late turns 52, 53%.
- **Candlewake over everything above: 69 of 294, then 84 of 294 (23%, 29%).** 24 of the medium games were used to pick the change.
- **Why it went:** the case rested on the first 24 small lands, and 60 more did not repeat it. What it took, it mostly took from the
  Crown, and the Clans gained as much as the Candlewake did.
- **The Crown's 3 of 24 on Noonfork was partly luck:** it won 10 of 36 on fresh seeds. Over all 60 it is 13 (22%), still under the range.
- A 30-game row is good to about 17 points, so no single row above settles anything.

## Diagnosis (24 medium lands, before any change)

- **Clans, turns 11 to 18:** they take 6.2 provinces per 10 turns and lose 6.4; the Crown loses 3.6. 62% of what they lose on turns 11 to
  26 is open land, 38% forts.
- **Not a pile-on.** Rivals take the Clans' land somewhat more than its size explains (Crown 456 against 388 expected, Candlewake 391
  against 348, six arms pooled on the same lands), and the other way round on Noonfork.
- **Battles without a leader are mostly lost, but the leader is not shown to be the cause.** Most are small fort garrisons being attacked. Those a leaderless
  army started itself were mostly won (Crown 53 of 63, Clans 45 of 58).

## The computer that sat at home (one player's duel, replayed)

A fresh player's Clans against a Normal Crown on the Twin Isle, seed 908188400 (`r1_clans_turn13.json` on `claude/ascendant-players-1223`):
"the enemy never attacked me". The Crown gave no march order from turn 8 to 12 and lost its capital on turn 13. Replayed with
`tools/autoplay/replay_save.gd`; its orders came out as recorded on 11 of 12 turns. One game, so a cause to test, not a rate.

- **Against the main Clans army, staying in was right.** The battle forecast on the true board gives the Crown's whole garrison 8% on
  turn 6 and 0% on turns 11 and 12. On turns 7 to 10 that army stood in a keep, where the forecast gives no open battle.
- **It missed the smaller chances.** On turn 5 (9 units home, land level at 5 each) the garrison beat the Clans' 2 war bears and ruler at
  Greenglade 100%. On every turn from 6 to 12 a Clans army of 2 to 5 units stood somewhere alone that it beat 100%. These are the odds of
  that battle by itself: not whether the garrison could reach it that turn, nor what the main Clans army would do to the capital meanwhile.
- **Why it did not see them:** `_size_garrison` keeps everyone in when all enemy armies within three moves, *added together*, are too much for
  this turn's recruits. It never asks about one army alone.
- **Fog makes it worse, but is not the cause.** The top of each sighting and a remembered army counted twice took the home garrison's
  rough strength on one turn from 0.27 of the threat to 0.19. Either is under what it needs.
- **Tried:** letting a garrison out when it beats all of them together. It never fired in this game, at 1.2, 1.5 or 2.0 times. Removed.
- **Now on, being measured: the sortie** (`AIPlayer._sortie`, Normal and up). When no enemy army can reach the capital this turn, the garrison steps one
  province out, to win land back or face an army next door, if it beats everything that could meet it there at 90%. Its note: "Marching out of
  Crownkeep to Highcrag to face the enemy army at Thornvale". In this game it goes out on turns 7 and 9, and the Crown's odds of holding the
  capital on turn 12 go from 67% to 96%. One game against recorded orders, so not a result.

## Tried and removed (24 medium lands each, the same seeds)

| arm | what it did | Crown / Clans / Candlewake | rival battles a game | quiet late turns |
|---|---|---|---|---|
| none | | 10 / 10 / 3 | 11.4 | 48% |
| spare | the capital keeps only the armies it needs | 9 / 10 / 4 | 9.9 | 50% |
| token | leave a fort that can't be held | 8 / 11 / 4 | 7.2 | 64% |
| spare + token | | 10 / 9 / 4 | 6.4 | 66% |
| stand | reinforce a fort when that holds it | 9 / 8 / 4 | 16.3 | 55% |
| spare + split | half a pinned capital stack marches with its leader | 9 / 8 / 6 | 10.8 | 45% |
| spare + stand + split | | 7 / 10 / 5 | 11.5 | 52% |
| lean | favour land and battles against the rival in front | 9 / 10 / 5 | 11.2 | 51% |
| save (Clans) | turn back to a fort next door that can be saved | 9 / 10 / 5 | 12.4 | 46% |
| hunt, Clans | land for its own sake all game | 4 / 15 / 4 | 15.3 | 48% |
| hunt, Clans and Candlewake | | 5 / 13 / 4 | 14.2 | 45% |
| **hunt, Candlewake (kept at first, removed after more games)** | | 6 / 9 / 6 | 12.2 | 47% |

No row of 24 settles a win rate. They were read for battles, quiet turns and land. The code of the
removed arms is in this branch's history, commits 834f6f2 to 40cdcd5; the hunt's is in 531133c.

## Tests

- **Whole suite on bd96bc1 (the play branch c0535e8 merged in): 3,092 passed, 0 failed, all 281 files, in four processes; 793 scripts compile, 0 failed.** Only this log and
  the balance rows have changed since.
- Before that:
- **Whole suite on 81cc24f (the play branch 2c7dcf7 merged in): 3,024 passed, 0 failed, all 277 files, in four processes; 788 scripts compile, 0 failed.** Only this log has
  changed since. 8 games with hired commanders are identical on ed9fc5f and 81cc24f.
- Before that:
- **Whole suite on ed9fc5f, in four processes: 3,010 passed, 2 failed, all 277 files; 787 scripts compile.** Both failures are in `test_muster_board3d.gd`: when it runs
  after `test_middle_seat.gd` with nothing between to reset the map, it draws the wrong land. The play branch (0b16921) fails the same way on that pair. Fixed by
  having the middle-seat test put the first map back.
- Before that, on 1caa152: 17 failed. Those two, and 15 that replay recorded games or play a fixed one: the sortie changed how the computer
  plays them. It now plays only in games with hired commanders, which every new game has by default and the recorded ones do not.
- 8 games with hired commanders (4 duels, 4 on Noonfork) are identical on 1caa152 and ed9fc5f, so rows from the first stand for the second.

## Also on this branch

- **Landing this branch lands the Candlewake's band gathering too.** It is the commanders lane's rule (`AIPlayer._sweep_bands`), it is not on the play
  branch, and it was on in both halves of the full check, so that check says nothing about it. It has since been measured alone ("Band gathering by itself").
- The commanders lane's d4b587a is merged with its switches on (band gathering, leader to host, stack split), and its art: caster commanders wear their mage's face. It was not re-measured by itself
  here. "Off" on 60 medium lands gives 27 / 21 / 10, against 29 / 18 / 11 on the play branch's 60: no visible change.
- `ASCENDANT_TITHES=flat5` and `ASCENDANT_WAKE=free6` are gone, with their code in `rules/` and their test; 8 Noonfork games were identical before and after.
- New bench tools: `tools/autoplay/job_trace.gd` with `job_report.py` (what each army was ordered to do) and `pile_report.py`.

### The sortie, measured so far (duels; the same seeds off and on)

| | off | on | difference, 95% |
|---|---|---|---|
| **120 plain duels:** quiet turns, last third | 73% | 65% | -11 to -4 points |
| rival battles per 10 turns | 1.4 | 2.0 | +0.35 to +0.67 |
| rival battles a game | 3.6 | 4.0 | -0.0 to +1.0 |
| turns a game, mean | 25 | 21 | -6.5 to -2.7 |
| **90 against the scripted land-grabber:** quiet turns, last third | 62% | 58% | -8 to +1 points |
| rival battles per 10 turns | 2.2 | 2.5 | +0.15 to +0.50 |
| computer wins | 86 of 90 | 85 of 90 | |

- Plain duel wins of 40, off then on: Crown v Clans 20-20, 18-22; Clans v Candlewake 26-13, 24-16; Crown v Candlewake 21-14, 23-15 (the rest undecided).
- **The worry was that it throws games away.** A big garrison left the capital empty in the last 4 turns of 39 of 118 lost duels (off: 18 of
  114), and 61 of the losers were still fairly even 5 turns before the end (off: 42). Both sides played it there, so win rates can't show it.
- **It does not, against another computer.** 240 duels, one side stepping out and the other staying home (`--b ai_home`): **135 wins to 97**, 8
  undecided (58% of those decided, 95% range 52 to 64%). Crown 21-19 and 23-14, Clans 24-16 and 28-11, Candlewake 23-14 and 16-23, each at or above
  what it wins when both stay home.
- **It is not punished by the "one big stack" player either** (90 a side): the computer wins 64, then 67. Battles and quiet turns there do not move.
- **Games of three are livelier, and nobody's wins move beyond luck** (60 medium lands and 60 Noonfork, the same seeds):

| | off | on | difference, 95% |
|---|---|---|---|
| rival battles a game | 9.9 | 12.1 | +0.6 to +3.9 |
| rival battles per 10 turns | 3.1 | 3.6 | +0.15 to +0.74 |
| quiet turns, last third (mean of games) | 58% | 54% | -8 to 0 points |
| turns a game, mean | 28.4 | 31.2 | +0.5 to +5.2 |
| wins, medium: Crown / Clans / Candlewake | 27 / 21 / 10 | 26 / 23 / 10 | |
| wins, Noonfork: Crown / Clans / Candlewake | 24 / 18 / 18 | 20 / 22 / 16 | |

  Most of the extra battles are on Noonfork (7.9, then 11.2); on medium lands the rise is within luck. Games of three get about 3 turns longer.

## One host for the Candlewake: tried and removed

From turn 15 in games of three: one host, one second band and the capital's garrison; everyone else goes to the host, bands standing together merge,
forts are not garrisoned for their own sake, and the host marches at the nearest rival province it can take. In history at bf3139a.

60 medium generated lands, the same seeds, sortie off on both sides:

| | off | one host |
|---|---|---|
| wins, Crown / Clans / Candlewake | 27 / 21 / 10 | 25 / 23 / 10 |
| their wins, median turn (10 games a side, so luck) | 36.5 | 29.5 |
| rival battles a game | 11.9 | 10.2 (-3.5 to 0) |
| quiet late turns (mean of games) | 53% | 56% (-2 to +9 points) |
| turns 15 to 22: armies, biggest army | 15.8, 13 units | 11.0, 21 units |
| turns 15 to 22: share of the army marching at rivals | 11% | 11% |

- **It gathered them and won nothing by it**, with fewer battles. Bigger stacks did not march at rivals more often.
- It fell short of what was asked: they still stood in 5 places, not 3 (new recruits, stacks that can't pass an enemy), and the host had a target it
  beat on 83% of turns 15 to 22, not all. A stricter version might do better; this one gives no reason to expect it.
- So, with the hunt for land, two different ways of playing the Candlewake on generated lands have now failed to lift them clearly.

### Why the host stands still (16 of those games replayed with each turn's reason; 188 turns with a target it beats by the rough guess)

- **Next to its target, it goes in:** 43 of 52 turns. Of the 9 it does not, 7 are walled forts with a garrison where the full odds were against it
  ("Not besieging Crowhold yet: in the open it is close (36%), counting the enemy armies within 1 moves").
- **Further off, it steps nearer on only 64 of 136 turns.** On the turns it stands still or turns away (81, any distance): 34 it pulls back from a
  stronger army next door, 21 the road is guarded by stronger armies, 10 it is called back to the capital, 5 it waits for others or rests, 11 other.
- **On 71 of the 188 turns the "host" is not the host.** What is free to march is under half the biggest stack (8 units against 64, medians). On 28 of those the
  biggest stack is at the capital, mostly held as its garrison; on the rest it is in the field with a job already (a battle, a siege).
- So "11% of the army marches at rivals" does not mean it refuses fights: that number counts marches at rival armies only, not taking their empty land.
- **One reason looked like a plain bug, for every faction.** Pulling back, the computer picks the safest neighbour, and between two as safe the one nearer home. Medium land seed 11,
  turn 17: 22 units at Quillwatch, holding 14 of the 16 provinces that win, Marltor next door the rival's, empty and out of every enemy's reach. The note: "Pulling back from
  Quillwatch to Kestrelshaw: a stronger enemy army is next to it".
- **Fixed, measured once, and taken out again** (000ed2a, `ASCENDANT_RETREAT`). 120 games of three with the sortie on, the same seeds, home then forward: Crown 38%, 45%;
  Clans 38%, 29%; Candlewake 22%, 22%; rival battles 12.1, 12.3 a game; quiet late turns 54, 54%. It lifted the Crown over its range, took from the Clans
  (-16 to -1 points), gave the Candlewake nothing and made nothing livelier. 60 medium lands and 60 Noonfork.

## Next computer-player session, first item: close out the land win

**The computer has no rule that finishes a land win it could have now.** Nothing counts whether the provinces it can take unopposed this turn and next
would reach the winning share. Not built tonight.

- **What it has instead** (`ai/ai_land.gd`): from 4 provinces short, "racing" makes every province worth more and sends idle armies to the nearest one
  they can take. Holding the share, it guards what it needs. But each army asks about a retreat, and about going home to a threatened capital, *before* it asks about land
  (`AIPlayer._field_move`), so the race never overrules either.
- **The replay:** medium land seed 11, turn 17, the Candlewake on 14 of 16. Racing was on: one army's note that turn is "Taking land for the win: heading for Mosswood (we
  hold 14 of the 16 provinces it takes)". The 22 units at Quillwatch pulled back first, past the rival's empty Marltor next door. On turn 18 they were
  sent back toward Marltor, still on 14 of 16. They won on turn 24.
- **To replay it:** check out bf3139a, then `ASCENDANT_SORTIE=off ASCENDANT_HOSTFROM=15 ASCENDANT_MAP=new-m ASCENDANT_OFFICERS=1 ASCENDANT_PACE=standard`,
  `tools/autoplay/job_trace.gd -- --from 10 --to 11`. It needs the one-host switch, which is no longer on this branch.
- **Warning from tonight:** letting *every* retreat take land (000ed2a) lifted the Crown to 45%. The rule should fire only when it finishes the game,
  and must be measured on all three factions: whoever leads most often gains most.

## The full check (81cc24f, new-game defaults, 120 games a map and 60 duels a pairing, the same seeds both ways)

Garrison at home -> garrison stepping out:

| | Crown | Clans | Candlewake | Rival battles a game | Quiet late turns |
|---|---|---|---|---|---|
| Noonfork | 40 -> 38% | 30 -> 31% | 28 -> 28% | 7 -> 9.5 | 55 -> 52% |
| Highnoon | 42 -> 44% | 30 -> 32% | 24 -> 20% | 11 -> 13.5 | 39 -> 39% |
| Longmarch | 39 -> 41% | 17 -> 19% | 33 -> 34% | 5 -> 5 | 57 -> 54% |
| Broadmead | 45 -> 47% | 31 -> 28% | 22 -> 18% | 10 -> 12 | 53 -> 51% |
| All four (480 each) | 41 -> 42% | 27 -> 28% | 27 -> 25% | 7.5 -> 9 | 51 -> 49% |

| Duels (60 each) | Garrison at home | Garrison stepping out |
|---|---|---|
| Crown beats Clans | 45%, 24.5 turns | 43%, 19 turns |
| Crown beats Candlewake | 67% of 54, 5 unfinished | 64% of 58, 2 unfinished |
| Clans beat Candlewake | 64% of 58, 2 unfinished | 65% of 60, 0 unfinished |

The rule makes for more fighting and quicker duels, and moves no win rate by more than four points. It does not mend the balance: with it on or off the Crown sits at the top edge of its range pooled (41 and 42%), the Candlewake is low on Highnoon and Broadmead and loses both its duels, and the Clans are low on Longmarch.

After merging the play branch at c0535e8 (head bd96bc1), 8 games with hired commanders replayed the same as on 81cc24f in every recorded field but clock time, so these rows are carried over.

## Band gathering by itself (81cc24f, the sortie on in both, the same seeds; `ASCENDANT_SWEEP=0` -> on)

| | without | with | difference, 95% |
|---|---|---|---|
| **480 games of three, four maps:** Crown | 43% | 42% | -5 to +3 |
| Clans | 28% | 28% | -4 to +4 |
| Candlewake | 24% | 25% | -3 to +4 |
| rival battles a game, mean | 11.4 | 11.3 | -1.0 to +0.6 |
| quiet late turns | 47.6% | 49.2% | -0.1 to +3.2 points |
| **180 duels:** Candlewake wins (of 120 it plays in) | 36.7% | 35.0% | |
| rival battles per 10 turns | 2.2 | 2.1 | -0.16 to +0.02 |
| quiet late turns | 57.7% | 59.6% | 0.0 to +3.8 points |

No single map moves a faction's wins outside luck. The largest is the Clans on Broadmead, 35% to 28% (-16 to +1). In Crown v Candlewake alone quiet turns go from
56% to 60% (+1 to +9), one clear result among many comparisons, so weak by itself.

The sortie by the same reckoning, from the saved games of the full check: rival battles a game (mean) 10.0 -> 11.3 on the maps (+0.6 to +2.2), quiet late turns 50.7 -> 49.2%
(-3.3 to +0.4, so not outside luck there); in duels battles per 10 turns 1.5 -> 2.1 (+0.4 to +0.7), quiet 70 -> 60% (-14 to -7), length 26 -> 21 turns; capitals
fallen on the maps 0.90 -> 1.03 (+0.05 to +0.20). No faction's wins move outside luck.

## Generated lands with the sortie (new-game defaults, the same seeds both ways; the rows are not in the ledger)

Garrison at home -> stepping out; wins as Crown / Clans / Candlewake. Small and large with the sortie ran on 81cc24f; medium is the earlier run ("The sortie").

| Lands | Games a side | At home | Stepping out | Rival battles a game (mean) | Quiet late turns |
|---|---|---|---|---|---|
| small | 60 | 23 / 22 / 11 | 24 / 22 / 11 | 9.8 -> 11.4 | 57 -> 56% |
| medium | 60 | 27 / 21 / 10 | 26 / 23 / 10 | 11.9 -> 12.9 | 53 -> 50% |
| large | 24 | 11 / 7 / 5 | 14 / 7 / 3 | 14.3 -> 13.9 | 47 -> 51% |
| all | 144 | 61 / 50 / 26 | 64 / 52 / 24 | 11.4 -> 12.5 (-0.4 to +2.4) | 53 -> 53% (-4 to +3) |

On generated lands the sortie does no clear good or harm: the gain in battles is not outside luck and quiet turns do not move. One thing does: more capitals fall,
0.91 -> 1.08 a game (+0.05 to +0.30). Large lands lean the wrong way (Candlewake 5 -> 3, quiet 47 -> 51%), but 24 games cannot tell. Off target either way:
the Crown wins 44% and the Candlewake 17%. Only 24 large lands were played, not 60.

## Still open

- **A Crown that gave its capital away** (one fresh player's duel, players lane, build 516476c, which does not have the sortie): it lost its ruler attacking neutrals on
  turn 5, marched its last army out of Crownkeep, lost it on the border, and the player walked in on turn 8. No save to replay, so the cause is not
  known. It is rare between computers: a capital fell by turn 8 in 2 of 120 duels, with the sortie off and with it on; by turn 12, 12 and 13.
  Against the "one big stack" player the computer lost its capital by turn 12 in 12 of 90 games, 10 with the sortie.

- The duels (Clans v Candlewake was 63% Clans on the play branch): the hunt cannot change them.
- The Candlewake on generated lands stay low: 10 of 60 on medium, 15 of 84 on small, 5 of 24 on large (large: Crown 11, Clans 7, one unfinished;
  14.2 rival battles a game, 34% quiet late turns).
- **The one failed rules check (large land, seed 18, turn 32) was the bench's mistake, not the game's.** Rookholt, a Candlewake keep, was held only by 3 summoned
  Snuffed. The Clans laid siege; the Snuffed faded at the end of that turn, after land changes hands, so the Clans stood there alone and took the
  keep on turn 33. The rules say so on purpose (`MagicRules._end_stale_siege`). A player saw, in order: the siege begin, the Snuffed fade, and
  next turn the keep captured "unopposed", with the Candlewake paid its 10 gold once more in between. The check now knows this case, with a test.
- The Clans losing land: a rules question now (For Alex, 5). Taking their own Moot was not looked at.
