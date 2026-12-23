# Cloud run 2026-12-22: the Candlewake's harvest, back at the drawing board

Branch `claude/ascendant-harvest-1222`, from `claude/ascendant-ai-1217` c5422b6, with `claude/ascendant-1221` and then the land-win lane's final head 1ffb5e0 merged in.
**The headline numbers were measured on that lane's ef4b5eb; 50 of 50 games replayed after the final merge came out identical. Win by land on, the computer playing for land (`hold`), the capital guard on in games of three.** Older
tables say what they were measured on.

## Handoff, 12-23

**On by default** (New game and Quick start; old saves play on without the healing)
- Resting: 10% of full health a turn in your own fort, the same every second turn on your own open land. Off: `-- --healing=off`. Numbers: `data/mending.gd`.
- The Pack Feeds: a Clans army that wins a battle mends 10% at once, on top of Lick Wounds. The Crown's and the Candlewake's small extras are 5%. All go off with the healing.
- A captured fort recruits after 1 turn, not 2. No switch: `FortData.CAPTURE_WAIT`.
- The computer rests only an army that has lost about two thirds of its health, and never its main army beside its target.

**Built, off**

| what | in the game | on the bench | why off |
|---|---|---|---|
| Upkeep | "Upkeep: on" on the New game screen, or `-- --upkeep=on` | `ASCENDANT_UPKEEP=on` | on the play branch the turn-12 land leader wins only 47% without it; 60 games with it showed no effect |
| The Taken Field | "Harvest: the Taken Field", beside the Candlewake preview box | `ASCENDANT_HARVEST=taken` | no effect shown in 60 games, and the Candlewake are in band (31% of 240) |
| The Procession, its dearer form, the Unburied, the Reaping | the same picker | `ASCENDANT_HARVEST=procession`, `procession_dear`, `unburied`, `reaping` | the choice is yours, below |

**Yours to decide**
1. The Procession: may the Candlewake's Wickwardens and Gleaners only rise from the dead, never be bought?
2. If yes: does one in three of the dead rise as Gleaners?
3. Is "The Pack Feeds" the right name?
4. The order-numbers wording for `design/UX_WAR_TABLE.md` (e2da733): merge it? The game already plays it that way.

**Not done:** no person has played the healing, the fort wait or upkeep for this log, and this lane ran no duels on them. Duels with hired commanders are the commanders lane's.

## 12-23: your rules from tonight's play

**Healing, on.** Rest a turn in your own fort and each wounded fighter gets back a tenth of its full health; on your own open land the same, but only every second turn. Resting
means neither marching nor fighting. From a quarter health to whole takes 3 to 8 turns in a fort, twice that outside. Nothing mends in a siege camp, in a besieged fort, under a curse, or in
a Candlewake army at flame 0. Everything that healed before adds on top and needs no rest. The Free Holds' garrisons never mend. The army's card says what it will mend this turn, or why not
(`docs/cloud-run-1222-harvest-shots/8_rest.jpg`, staged). Off: `-- --healing=off`. Numbers: `data/mending.gd`.

The Crown and the Candlewake have one small extra each, 5% of full health: a Crown army led by a commander mends while it besieges; a Candlewake army at flame 2 or
more mends even on the march.

**The Pack Feeds, on** (the Clans' own, your pick; the name is mine, yours to change). A Clans army that wins a battle mends at once: a tenth of full health for every wounded fighter still
standing. It adds to a commander's Lick Wounds. The battle report says how much. Number: `MendData.PACK_PCT`. At 20% it won the Clans no more than at 10% (33% and 32% of 60 games).

**A captured fort recruits after one turn, on.** Taken on turn 7, it recruits from turn 9. The wait was 2 turns; the report counted the current turn and so said "in 3 turns". Number:
`FortData.CAPTURE_WAIT`.

**How they play** (computer against computer, games of three, 120 each, win by land on, harvest as shipped; luck moves a win rate about 4 points and battles about half a battle):

| | wins Crown / Clans / Candlewake (25-42%) | rival battles a game | last third: turns without one | median length |
|---|---|---|---|---|
| the old game | 35.8 / 25.8 / 37.5 | 9.1 | 53% | 25 |
| healing 15% / 7%, old fort wait | 37.5 / 20.0 / 40.0 | 7.5 | 59% | 23 |
| fort wait 1, no healing | 35.3 / 20.2 / 43.7 | 8.1 | 56% | 24 |
| both, healing 15% / 7% | 40.8 / 16.7 / 42.5 | 8.4 | 56% | 25 |
| **both, healing as it is now, a bolder computer** (before The Pack Feeds) | **35.8 / 22.5 / 39.2** | **8.7** | **58%** | 25 |

That table is Noonfork alone. With The Pack Feeds, 60 games (30 on Noonfork, 30 on Highnoon; luck moves a share about 13 points): 33 / 32 / 33, 9.8 rival battles a game, 57% quiet. The
end of a game is no livelier than it was.

**Upkeep, built, off, yours to try:** "Upkeep: on" on the New game screen, or `-- --upkeep=on`. *The first 400 gold's worth of soldiers cost nothing to keep. The next 150 gold's worth cost 1
gold a turn, the 150 after that 2, then 3, and so on.* So 550 of soldiers cost 1 gold a turn, 850 cost 6, 1,300 cost 21 and 2,000 cost 62. It comes out of the turn's income and never the
treasury; nobody deserts; a faction that can't pay earns nothing that turn. Nobody had passed 400 by turn 5 in any test game. The gold's hover, the recruit list, the turn report and the Codex
say it (`docs/cloud-run-1222-harvest-shots/9_upkeep.jpg`, staged). Numbers: `rules/upkeep_rules.gd`.

60 games a row, 30 on Noonfork and 30 on Highnoon, this branch, computer against computer:

| | turn-12 land leader goes on to win | decided, then to the end | wins Crown / Clans / Candlewake | rival battles | last third: turns without one | median length |
|---|---|---|---|---|---|---|
| none | 69% | turn 21, then 10 | 33 / 32 / 33 | 9.8 | 57% | 30 |
| **on (`worth:400:150:1`)** | **55%** | turn 21, then 8 | 40 / 27 / 32 | 11.5 | 54% | 31 |
| twice as steep (`worth:400:150:2`) | 51% | turn 18, then 8 | 38 / 25 / 37 | 9.4 | 54% | 28.5 |
| by heads, not price (`curve:30:10:2`) | 57% | | 48 / 28 / 22, Highnoon 70 / 20 / 7 | | | |

**On tomorrow's game (the play branch ab5dbedd: hired commanders, The Pack Feeds, Standard pace) there is no snowball left at turn 12 for upkeep to slow.** Same maps, 60 games a row; the row
without is the pace lane's:

| | turn-12 land leader goes on to win | decided | wins Crown / Clans / Candlewake | rival battles | last third: turns without one | median length |
|---|---|---|---|---|---|---|
| none | 49% (36-63) | turn 20 | 38 / 37 / 23 | 10 | 43% | 30.5 |
| on | 43% (30-57) | turn 21 | 43 / 33 / 23 | 10 | 42% | 29 |

So it stays off there on these numbers. They are computers playing computers: whether a person still runs away with it is yours to say, and the switch is there to feel the difference.

In the first table, sixty games can't prove the leader's drop (about 13 points either way on each figure), nor the Crown's rise. Counting heads fell hardest on the Candlewake's many cheap soldiers, so it was dropped.

**Is stomping still fun?** Not asked of a person. The stand-in is one computer at Normal against two at Easy, 60 games each way. The strong one won 55% without upkeep and 47% with it. Once it had
the most land and an army half again as big as the next, it won 25 of 26 without and 18 of 20 with; from there victory took 5 turns without and 7.5 with, and from a quarter bigger 11.5 either way.

**The Candlewake are not low after all.** The pace lane then played 120 games a map on the play branch's newer head (89d41cb6, commander prices retuned, upkeep off): Noonfork 37 / 28 / 33, Highnoon 41 / 30 /
29, all 240 games 38.8 (33-45) / 29.2 (24-35) / 30.8 (25-37). The turn-12 land leader goes on to win 47%. So the 23% of 60 games below was luck, or the old commander prices, and the Taken Field isn't
needed. Upkeep's 43 / 33 / 23 and 43% show nothing against this row either.

**A lift for the Candlewake, built, off: the Taken Field.** On the play branch they win 7 of 30 games on each map, with as much land and the biggest average army late on. So this pays for a won battle, not
for land: any army of theirs that beats a rival on land they don't own raises one Wickwarden for every 4 enemy dead. Half-Death's Harvest is unchanged; a win at home or over a Free Hold pays nothing.
Switch: "Harvest: the Taken Field" beside the preview box, or `ASCENDANT_HARVEST=taken` on the bench. Rows: `docs/bench-1222/taken-field/`, 60 games of three on the play branch, against the pace lane's row without it:

| | wins Crown / Clans / Candlewake | the Candlewake on Noonfork, Highnoon | rival battles | decided |
|---|---|---|---|---|
| none | 38 / 37 / 23 | 23%, 23% | 10 | turn 20 |
| the Taken Field | 37 / 35 / 27 (17-39) | 30%, 23% | 9 | turn 17 |

Two more wins in 60 is no evidence that it helps. It stays off, and no duels were run with it.

(Read this with the 240 games above: it explains the 60 games in which they won 23%, not a lasting weakness.) **Why do the Candlewake have the most army and win least? They are scattered, and they lose the fair fights.** The 60 games above, replayed battle by battle on the play branch ab5dbedd (each came out
as recorded). At turn 20 they have 17.5 armies in 5.7 places; the Crown have 8.2 in 3.0, the Clans 8.9 in 3.7. So 62% of their battles against rivals (301 of 483) are fought with less gold's worth of
soldiers than the enemy, against 40% for the Crown and 47% for the Clans, and they won 5 of those 301. More than half their battles (257) have no leader present, and they won 22 of them. When the armies are
worth about the same (within a quarter) they won 8 of 36, the Crown 23 of 48 and the Clans 36 of 50. In those fights they bring more bodies (48 against 34), start 2 morale lower (6.2 against 8.2),
break at 51% losses against 61%, and in 25 of the 28 they lost they broke on morale rather than being killed off. **Armies too big for their leader are not what sets them apart:** that costs them 3.1 morale in
those fights and costs the enemy 2.8. **Nor is an empty capital:** it fell to a smaller army than they had elsewhere 7 times in 20, the Clans' 5 in 17, the Crown's 7 in 15. When they have the
biggest army at turn 20 they win 11 of 23; when it is also gathered in the biggest single force, 9 of 13. This shows what goes with losing, not what a fix would do. Rows and script:
`docs/bench-1222/candlewake-loss/`.

## What is and is not in this branch (checked 12-22 against every branch on GitHub)

Everything on GitHub is in this branch, except what this table says and the interface-looks lane that started from it tonight (`claude/ascendant-factionui-1222`).

| branch | its idea | in this branch? |
|---|---|---|
| `claude/ascendant-tickets-1217`, its last commit | the War Table spec says order numbers stay for the turn | **not yet: needs your OK.** The game already plays it that way; only `design/UX_WAR_TABLE.md` still says numbers re-flow. Agents don't edit `design/` without your word, and here your word came second-hand |
| `cw10-base` (PR #266, open) | the Candlewake's base pictures, and the tool that makes models from the ones you keep | **the tool is ported** (`tools/ludo/asc_cw_host.py`). Not the art: the pictures wait for your verdict in `review/cw_base` on your own computer, and until then the Candlewake are code-drawn figures. Its `studio/` credit rows stay on the PR |
| `cw-11-bands` | measure every Candlewake balance band | **in, in another form** (`tools/autoplay/pair_matrix.gd`). Two missing readings ported: how often each side of their path wins (P1c), and Harvest's share on each |
| `cw-7-screens`, `cw-7-three-faction-screens` | three factions on the new game, build, title and victory screens | **in, in another form** since 12-09 (abeb4bc). One missing fix ported: the art didn't know the Candlewake's mage and summons were theirs. One difference stays: there the preview box was remembered between launches, here it starts unticked |
| `balance-builds-experiments` | three tries at a stronger computer, marked "not for merge" | the first two **are in** (#131: rulers march, the computer judges morale as battles do). The third, counting its own ruler's strength, is **dead**: its own test had one build winning 92-94% |
| `assets/asc-style-probe` (PR #12) | three art styles to choose from | **dead, on purpose:** you picked Bright Cel on 09-30, and the PR says not to merge it |

Switches that are in but off: the harvest designs (`procession` is the recommended one), the dearer body, and the land lane's Clans proposals. Nothing in this pass changed a rule, a number or a default.

## Pictures (`docs/cloud-run-1222-harvest-shots/`)

One staged battle at Deepwood (nine Crown fighters against the start army, a second army and Half-Death), resolved with the same orders and
the same dice under each rule, so what differs is the design. Staged for the picture, not a game as played; the numbers are the designs' last ones. Made by
`tools/shots/harvest_shots.gd` and `harvest_pairs.py`. The white dots are this box's software renderer's trees.

| picture | shows | what is still wrong |
|---|---|---|
| `1_today_vs_reaping.jpg` | two rise today, nine under the Reaping, and the map says "9 rose" | it happens by itself: the player had nothing to decide |
| `2_today_vs_unburied.jpg` | nine dead lie there, and the card says what a quiet turn raises and costs | the card needs six lines to say it, and pushes the armies off the bottom |
| `3_today_vs_procession.jpg` | the recruit list: Wickwardens and Gleaners say "they only rise", with no price | two dead rows sit at the top of the list all game |
| `4_procession_raise.jpg` | the army stays a quiet turn: seven rise for 28 gold, two as Gleaners; the map says "7 rose" beside "2 dead" | the mark is a small word and icon, not a moment: no crows lift, nobody stands up |
| `5_procession_burial.jpg` | the Crown's card says how to bury; a turn later the map says "9 buried" | burying is automatic, so a player may do it without knowing (the corner plaque says "vs Aurel Crown" because the seat was swapped for the picture) |
| `7_dearer_turn12.jpg` | the filed "dearer" rule on the Plan: 7 dead for 28 gold, or 49 of which you can pay for 4 | staged; the box holds five lines, so with the dead in three or four provinces the end may still be cut off |
| `6_chart.jpg` | today against the Procession on the final build, games of three and one on one | the Unburied and the Reaping aren't on it (not measured on this build); the shaded 15-25 is this lane's reading of "about 20%" |

## HANDOFF (kept current)

- **Done:** the diagnosis, eight cards, three designs behind `GameState.harvest` (`""` = the game as it ships), the measurements, three fresh players, the
  replacement text. The recommended design is `procession` as it stands in `data/dead.gd`.
- **Next, if it is a yes:** make the choice last past turn 7 (For Alex, call c; the first try, `procession_dear`, failed on balance), and teach the computer to race for the dead. Then measure again, both kinds of game.
- **Bench rows:** `docs/bench-1222/harvest/` (the final build; `before-last-merge/` holds the 1221 ones). Tools: `host_trace.gd/.py` (where the host comes from), `kits.py` (builds on the same seeds), `harvest_chart.py`,
  `tools/shots/harvest_shots.gd`. Run a design with `ASCENDANT_LAND=1 ASCENDANT_HARVEST=procession tools/autoplay/bench.sh OUT 3w pairs`.
- **Traps:** games of three alone passed a design that lost two-seat games 17 to 83; always run both. And read the "Problems" line of `pairs.md`: see Measurements.

## For Alex

**The recommendation, in five lines.**
1. Take **the Procession**: your corpses that stay on the map, plus your "they can't recruit, only raise".
2. Wickwardens and Gleaners can't be bought. The fallen of every battle lie where they fell; stand there a quiet turn and up to 4 rise, 4 gold each.
3. An enemy who stands there a quiet turn buries them, and after 3 turns they are gone.
4. It makes 19% of the army (today 2%). The Candlewake win 28% of games of three (today 37%); one on one the Crown win 56% against them (today 42%), the Clans 34% (37%).
5. It is off. To try it: New game, tick Candlewake, set "Harvest: the Procession".

**What isn't solved.** All three fresh players liked the opening and said the choice fades after about turn 6 (for one it came back on turns 13-14): by then 4 gold is
small change, and a second army walks behind the first and collects. No computer rival ever raced one of them to a field.

**Your calls.**
- (a) The Procession, yes or no. The text for CANDLEWAKE.md is ready below.
- (b) **One in three of the dead rises as a Gleaner.** This is the smallest fix for Hungry Gleaners and Red Gleaners, which improve a unit you can no longer buy. It is
  built, behind the same switch. Yes, or put Gleaners back on the shop's list.
- (c) What keeps the choice alive late. My pick, a body that costs more as the army grows, is now built and measured, and **as it stands it fails**: it makes the decision real
  (`7_dearer_turn12.jpg`) but drops the Candlewake to 21% of games of three. It stays filed, off. If you want to go on with it, the next try is a price that *starts* lower
  and then grows. The other idea, raising cools the flame even in a harbour, is untried. Neither has to hold up (a).

**The alternatives.** *The Unburied* is the same idea with Gleaners still for sale: as good in games of three, a little too strong one on one (measured before the last merge). *The Reaping* (simply
more after a battle) reached 12% on its first try, but it gives the player nothing to decide.

**Your question about Mother Tallow:** in games of three her preset wins because it is rich, not because of her: swap Half-Death into her chair and it wins as often.
One on one it isn't the better build at all. **Heavy Tithes and Tallow Levy** need no extra cost if you take the Procession: Tallow Levy then stops selling cheap
soldiers, and her preset wins 13 of 36 games of three (36%) against Half-Death's 21 of 84 (25%). If you don't take it, the lead stays (19 of 36 against 26 of 84), and
Tallow Levy is the one to price up.

## The diagnosis, one page

**What Harvest is today.** One line on one ruler: once a turn, when Half-Death itself stands in a won battle in a province, 1 Wickwarden
rises (2 with 6 or more kept power, 1 over a Free Hold). Mother Tallow has none. Nothing on the map shows it, nothing about the battle
changes it (three dead or forty raise the same one), and there is no choice in it beyond bringing the ruler.

**How they really play** (the bench's 60 games of three, seeds 1-60, traced turn by turn with `tools/autoplay/host_trace.gd`):

| Candlewake build | games | won | regulars gained a game | bought | Harvest | the Risen |
|---|---|---|---|---|---|---|
| all | 60 | 20 | 198 | 82% | **2.1%** | 14% |
| the Harvest Moot (Half-Death) | 25 | 3 | 156 | 78% | 3.7% | 16% |
| the Long Procession (Half-Death) | 17 | 3 | 125 | 78% | 4.9% | 14% |
| the Vigil (Mother Tallow, no Harvest) | 18 | **14** | 324 | 86% | 0% | 12% |

| turns | bought a turn | Harvest a turn | Risen a turn | host | their battles a turn | won |
|---|---|---|---|---|---|---|
| 1-5 | 2.5 | 0.37 | 0.20 | 10 | 0.64 | 98% |
| 6-10 | 3.0 | 0.08 | 0.23 | 19 | 0.38 | 83% |
| 11-20 | 5.4 | 0.09 | 1.19 | 44 | 0.32 | 51% |
| 21-30 | 6.3 | 0.09 | 1.09 | 63 | 0.43 | 47% |

| where the living fall, a game | battles | the living dead |
|---|---|---|
| battles the Candlewake win | 8.8 | 62 |
| battles they lose | 5.2 | 13 |
| **battles between other people** | 11.3 | **117** |

**Why it is 4%** (Harvest-ruler games; 2% over all of them). Three things multiply, and the size of the number is the least of them:
1. *The ruler isn't there.* Of 3.4 battles a game won over a rival, Half-Death stands in 0.9. Harvest is busiest on turns 1-5, against
   Free Holds, and then all but stops.
2. *It doesn't grow.* Recruiting goes from 2.5 a turn to 7; Harvest is 1 whatever fell. A battle that leaves 40 dead raises one.
3. *Most of the dead are nobody's.* 192 of the living fall in a game; Harvest takes about 4. The biggest pile, two thirds of it, is in wars
   the Candlewake aren't in and today have no reason to look at.

**Something this turned up:** the ruler the faction's signature belongs to is the one that loses. Half-Death's two presets win 6 of 42 games
of three; Mother Tallow's wins 14 of 18, by buying twice the army (Tallow Levy, Heavy Tithes). A harvest that only helps "the
Candlewake" would feed the ruler that doesn't need it, so the design has to lean on Half-Death.

**What "integral, without being the only thing they do" should feel like at the table.** Every turn a Candlewake player looks at the map and
asks *where are the dead, and who gets to them first?*, the way a Clans player looks at where the Fang can recruit. After a big battle, theirs or
anyone's, there is something lying there they want. Getting it costs a turn, a flame or a risk, so some turns the right answer is to leave
it. About one soldier in five got up off a battlefield; gold still buys the rest; and the player across the table can see it coming and do
something about it.

## Why Mother Tallow's preset wins (Alex's question, 12-22)

**In games of three only.** One on one today her preset wins 19 of 34 and the Harvest Moot 34 of 52. What follows is games of three before the merge.

**The mandates, not the ruler.** The recorded games can't tell (the seed picks the preset), so the same 30 games of three (seeds 1-30, the
game as it ships) were replayed under five builds, one thing swapped at a time (`host_trace.gd --build`, `kits.py`; the swaps were made in
throwaway copies, not in the game).

What the presets are:

| | ruler | mandates | kept power | the computer's role for the ruler | path it leans to |
|---|---|---|---|---|---|
| the Ninth Chandler's Vigil | Mother Tallow | Kindling, Tallow Levy (Wickwardens 5 gold, not 8), Heavy Tithes (+2 gold a province) | 0 | home | Golden 3:1 |
| the Harvest Moot | Half-Death | Kindling, Iron Discipline | 4 | field | Red 2:1 |
| the Long Procession | Half-Death | none | 10 | field | Red 3:1 |

| | A Vigil | B Vigil, Half-Death at home | C Vigil, Half-Death in the field | D Moot | E Moot, ruler at home |
|---|---|---|---|---|---|
| games (same seeds) | 30 | 30 | 30 | 30 | 30 |
| won | 20 (67%) | 19 (63%) | 22 (73%) | 8 (27%) | 3 (10%) |
| capital lost; median turn | 10; 31.5 | 10; 39.0 | 8; 30.0 | 22; 24.0 | 26; 24.0 |
| first one out | 3 | 2 | 4 | 12 | 16 |
| regulars at turn 5 / 10 / 15 / 20 | 19 / 40 / 83 / 136 | 19 / 40 / 84 / 142 | 23 / 55 / 109 / 166 | 12 / 24 / 37 / 52 | 13 / 19 / 33 / 38 |
| provinces at turn 5 / 10 / 15 / 20 | 3.9 / 7.8 / 7.9 / 9.2 | 3.9 / 7.8 / 8.0 / 9.3 | 5.6 / 8.9 / 10.0 / 10.4 | 5.4 / 6.4 / 6.3 / 6.8 | 3.2 / 5.8 / 5.6 / 5.5 |
| income at turn 5 / 10 / 15 / 20 | 36 / 79 / 84 / 97 | 36 / 79 / 85 / 99 | 50 / 91 / 104 / 111 | 38 / 45 / 45 / 50 | 24 / 42 / 39 / 41 |
| armies at turn 5 / 10 / 15 / 20 | 3.8 / 8.8 / 16.8 / 22.3 | 3.8 / 8.8 / 17.0 / 22.9 | 4.4 / 11.2 / 18.8 / 27.7 | 4.1 / 7.6 / 10.7 / 12.1 | 3.1 / 6.2 / 9.0 / 9.8 |
| regulars in the capital at turn 5 / 10 / 15 / 20 | 7 / 9 / 20 / 16 | 7 / 9 / 19 / 25 | 6 / 10 / 15 / 22 | 3 / 7 / 11 / 12 | 6 / 5 / 11 / 11 |
| gold unspent at turn 5 / 10 / 15 / 20 | 39 / 84 / 86 / 112 | 39 / 84 / 89 / 116 | 59 / 96 / 111 / 118 | 42 / 48 / 50 / 61 | 27 / 45 / 44 / 43 |
| recruits a turn, turns 1-10 / 11-20 | 4.1 / 10.2 | 4.1 / 10.4 | 5.5 / 12.3 | 2.3 / 3.5 | 1.9 / 3.3 |
| gold spent on them a turn, turns 1-10 / 11-20 | 35 / 71 | 35 / 72 | 45 / 86 | 31 / 37 | 25 / 33 |
| ruler at home / with an army / alone / dead, turns 1-20 | 99% / 1% / 0% / 0% | 99% / 0% / 0% / 0% | 9% / 81% / 9% / 1% | 17% / 74% / 9% / 0% | 99% / 1% / 0% / 0% |
| ruler's deaths a game | 0.3 | 0.5 | 0.3 | 0.4 | 0.9 |
| ruler's deaths by turn 10, a game | 0.0 | 0.0 | 0.1 | 0.1 | 0.0 |
| battles over Free Holds by turn 10: fought, won | 5.0, 100% | 5.0, 100% | 6.2, 99% | 5.4, 98% | 3.9, 97% |
| battles with rivals, turns 1-20: fought, won | 3.6, 48% | 3.7, 46% | 4.1, 62% | 2.7, 40% | 3.1, 44% |
| ...of them with the ruler in it | 6% | 4% | 20% | 19% | 11% |
| Golden / Red Wake | 22 / 8 | 22 / 8 | 22 / 8 | 5 / 25 | 5 / 25 |
| Wickwardens in the host at turn 15 | 82% | 83% | 85% | 42% | 40% |

**Read.**
- *The ruler's kit:* A against B, only the ruler swapped: 20 and 19 wins, and the same game to turn 10. Vigil and Harvest, as they are, both
  weigh next to nothing here.
- *The mandates:* C against D, the same ruler in the same role: 22 and 8. (They also differ in kept power, 0 and 4, and in the path they
  lean to; those were not separated.) Twice the income by turn 10 and a cheaper soldier give 2.6 times the host by turn 20.
- *The computer's play:* the ruler in the field did better than at home in both pairs (22 to 19, 8 to 3), more land and more income early.
  At 30 games those gaps could be luck; there is no sign that marching costs Half-Death the game.
- *How they lose:* outnumbered. The Moot's capital falls in 22 of 30 games, at a median turn 24, and it is the first one out in 12.
- *Why Harvest is small anyway:* Half-Death marches with an army about three turns in four, but it is in 19% of the battles with rivals.

**What it means here:** a design should not need the ruler present, and taking Wickwardens off the shop's list closes the gap between the
builds, because Tallow Levy then does nothing. That mandate would need a new effect.

## The design cards

Ranked on fun and identity first, balance second. "Rises" always means as Wickwardens, unless a card says otherwise.

### 1. The Unburied (your corpses in a region) - PROTOTYPED as `unburied`
- **Fantasy:** the dead lie where they fell, crows over the field, until somebody deals with them; the Candlewake are who comes at night.
- **Rule:** the living that fall in any battle, whoever fought it, lie in that province and are shown on the map. A Candlewake army that
  ends its turn there raises some of them into its ranks. An enemy army that ends a turn there without a battle buries them all. In the
  open they are gone after a few turns; on the Candlewake's own Wake they keep.
- **Numbers (as measured last):** they rise only in a turn with no battle there, 3 a province a turn, 1 or 2 more where Half-Death stands, 4 gold each; gone after
  3 turns everywhere; Wickwardens can't be bought; Tallow Levy raises one more. (The first draft was free, raised in the battle's own turn, and let the
  dead keep on the Wake; the bench and the fresh player both said why not.)
- **You decide:** stay a turn to raise the rest and let the flame drop, or march on hot and leave them; whose war to walk behind; whether
  to give battle on your own Wake, where the dead keep.
- **The enemy can:** stand a turn and bury them, fight away from the Candlewake's land, or hold the field after a win.
- **Costs elsewhere:** Harvest stops being only Half-Death's (it becomes "more where it stands"), so Mother Tallow's games have it too.

### 2. The Procession (they can't recruit, only raise) - PROTOTYPED as `procession`
- **Fantasy:** nobody enlists in this army. Every soldier in the line is somebody who died.
- **Rule:** card 1, and Wickwardens and Gleaners can't be bought at all. Gold buys only the great bodies (the Hundred-Wick, the
  candlebeasts), the Lamplighter, mages, engines and forts. Deep Wake's trickle stays as it is today.
- **Turn 1:** the start army (2 Wickwardens, Gleaners, the Hundred-Wick, the Lamplighter) is all the line there is; gold goes on one
  Hundred-Wick or beasts, and the first Free Hold is the first graveyard.
- **Numbers (as measured last):** card 1's rule, 4 a turn and no more than one for each fighter who stays, 2 or 3 more where Half-Death stands, 4 gold each; one in three rises as
  Gleaners. The Risen stay at today's pace.
- **You decide:** card 1's choices, with real hunger behind them: a quiet turn is a turn the line doesn't grow.
- **The enemy can:** starve them: bury, and refuse battle.
- **Costs elsewhere:** Tallow Levy's cheaper Wickwardens mean nothing, so it raises one more a turn instead. Hungry Gleaners and the Red Wake's Red
  Gleaners would have had nobody to improve, which is why one in three rises as a Gleaner.

### 3. The Bier (every soldier needs a body)
- **Fantasy:** the host drags its dead behind it on carts, and every candle poured needs one.
- **Rule:** a second purse beside gold: bodies. Armies gather them from battlefields, held land gives a few, and every recruit costs its
  gold and a body (the Hundred-Wick three).
- **You decide:** when to spend bodies on line and when to save for the Hundred-Wick; where to send the carts.
- **The enemy can:** beat the army that gathers, bury the field.
- **Costs elsewhere:** a whole second currency on every screen that shows a price, and the raise moves from the battlefield to a menu.

### 4. Borrowed Light (raised troops that burn out)
- **Fantasy:** the freshly dead burn bright and short.
- **Rule:** after a win, half of all the dead there rise at once, both sides'. They last 3 turns, and each win relights them.
- **You decide:** spend the wave now or lose it; the next fight has to be in reach before you take this one.
- **The enemy can:** give ground for three turns and let the wave gutter out.
- **Costs elsewhere:** it says again what Wick already says (win or fade), with a second clock on some units of an army.

### 5. The Consecrated Ground (raising tied to the Wake)
- **Fantasy:** where the candles have burned longest, nobody stays dead.
- **Rule:** after any battle on their own Wake, 1 in 4 of the dead rise at Sitting Up, 1 in 3 on the Wake-Line, 1 in 2 in Deep Wake;
  elsewhere none.
- **You decide:** give ground and fight at home, or attack without the dead.
- **The enemy can:** never fight there: raid the edges, besiege from outside.
- **Costs elsewhere:** it rewards sitting at home, against the tide the faction is meant to be. Better as one line of card 1 (the dead
  keep on the Wake).

### 6. The Reaping (simply more from a battle) - PROTOTYPED as `reaping`
- **Fantasy:** they win, and there are more of them.
- **Rule:** every battle the Candlewake win raises 1 for every 3 enemy dead at once, 1 for every 2 (then every 1) where Half-Death fought.
- **You decide:** little: whether Half-Death is in the big battle.
- **The enemy can:** not lose.
- **Costs elsewhere:** nothing to learn; it is a bonus for already winning.

### 7. The Rendering (a ritual that spends corpses)
- **Fantasy:** what is left of a battlefield, poured into one body.
- **Rule:** a ritual on card 1's dead: 6 dead in a province become one Hundred-Wick there, or a candlebeast in Deep Wake.
- **You decide:** many small bodies or one great one.
- **The enemy can:** bury first.
- **Costs elsewhere:** needs card 1 under it and a mage to cast it. The natural second step if card 1 is taken.

### 8. The Toll (the living pay for their dead)
- **Fantasy:** a bell rings over the field, and the families pay to have it stop.
- **Rule:** the Candlewake standing on a field of the dead may raise them or ransom them: the owner pays 3 gold a body or watches them rise.
- **The enemy can:** pay.
- **Costs elsewhere:** an offer and an answer between two players in simultaneous turns: a new kind of order. Not for this milestone.

## How it is built

- `GameState.harvest` names a design (a row of `data/dead.gd`), saved only when set; `""` is the game as it ships and saves the bytes it
  always did. `GameState.dead` holds the dead on the land, saved only when some lie. The rules are `rules/dead_rules.gd`.
- Switch it on: `-- --harvest=unburied` on the command line, `"harvest"` in a game's config, or `ASCENDANT_HARVEST=unburied` for the bench.
- "The dead" are the living that fell: any other side's regulars and commanders, the Free Holds' included. The Candlewake's own are spent
  wax and leave no body, so a lost battle doesn't refund itself.
- Last week's lever (`harvest_trial`, bigger numbers and a cap on the computer's recruiting) is not used and not touched.

## Measurements

Where a table doesn't say otherwise it is against c5422b6 (no land-share win, no capital guard), computer at Normal in every seat, every system on. Sixty games move a win rate about
6 points by chance, thirty about 9.

### The recommended design on the final build (ef4b5eb merged)

Every row: computer at Normal in every seat, every system on, win by land on (`ASCENDANT_LAND=1`), capital guard on in games of three (as shipped). "Land play" is
`ASCENDANT_LANDPLAY`: `hold` as shipped, or `off`. "Harvest" is `ASCENDANT_HARVEST`. Luck moves a win rate about 4 points at 120 games, 6 at 60.

| games of three | Harvest | land play | seeds | share | Crown / Clans / Candlewake (25-42%) | seat 1 / 2 / 3 | median length |
|---|---|---|---|---|---|---|---|
| **today** | off | hold | 1-120 | 2.3% | 35.8 / 25.8 / 37.5 | 30.8 / 38.3 / 30.0 | 25 |
| **the Procession** | procession | hold | 1-120 | **18.8%** | **43.3 / 27.5 / 28.3** | 34.2 / 36.7 / 28.3 | 22 |
| ...first half | procession | hold | 1-60 | 18.6% | 45.0 / 28.3 / 25.0 | 33.3 / 40.0 / 25.0 | 22 |
| ...second half | procession | hold | 61-120 | 18.9% | 41.7 / 26.7 / 31.7 | 35.0 / 33.3 / 31.7 | 25 |
| the Procession, land play off | procession | off | 61-120 | 18.8% | 40.0 / 26.7 / 33.3 | 26.7 / 45.0 / 28.3 | 26 |
| today, land play off (the land lane's row) | off | off | 61-120 | not recorded | 45.0 / 20.0 / 31.7 | 33.3 / 30.0 / 33.3 | |

| two seats, 60 games a pair, seeds 1-30 in both orders | Harvest | share | Crown against them (40-60%) | Clans against them (40-60%) |
|---|---|---|---|---|
| **today** | off | 2% | 42% | 37% |
| **the Procession** | procession | **17%** | **56%** | **34%** |

**Read.**
- *The share* is where it was asked for, and shorter games don't starve it: 18.8% with the computer playing for land and 18.8% without.
- *Out of band:* the Crown by 1.3 points in games of three, and the Clans by 6 one on one.
- *Not tuned further, on purpose.* The two misses pull opposite ways. A cheaper body, a higher cap or a longer fade makes the Candlewake stronger everywhere: that
  helps against the Crown and pushes the Clans further under. This is reasoned from the ablation below, not tried on this build. The Clans' miss
  is today's game's too (37%, and 3 points is luck at 60 games); the design moves the Crown's duel from 42% to 56%, inside the band.
- *The Candlewake pay for it:* 28% of games of three against today's 37.5%. Still near a third, at the low end.
- *Ruler:* Half-Death's presets win 21 of 84 with a share of 20.8%, Mother Tallow's 13 of 36 with 15.0%.

### Filed, off: a body costs more as the army grows (`procession_dear`)

The Procession, and each body costs 4 gold plus 1 for every 10 fighters in *all* the Candlewake's armies as the turn begins. The whole host counts, not the one army: every
fresh player sent a small second army behind the first to collect, and a price per army would leave that trick at 4 gold. The computer weighs the price and stops keeping gold
back once a body costs more than the 8 a Wickwarden was sold for. Same settings as the table above (land play `hold`, guard on in games of three).

| | Harvest | share, games of three | Crown / Clans / Candlewake, seeds 1-120 | seeds 1-60 | seeds 61-120 | duels: Crown / Clans against them | share, duels |
|---|---|---|---|---|---|---|---|
| the Procession | procession | 18.8% | 43.3 / 27.5 / 28.3 | 45.0 / 28.3 / 25.0 | 41.7 / 26.7 / 31.7 | 56% / 34% | 17% |
| **dearer as you grow** | procession_dear | 14.6% | **45.8 / 32.5 / 20.8** | 46.7 / 30.0 / 23.3 | 45.0 / 35.0 / 18.3 | 52% / 37% | 14% |

- *Does it bring the Crown back inside the band?* **No: it goes further out**, 43.3 to 45.8, and the Candlewake fall under their floor. Anything that makes a body dearer weakens the
  Candlewake, and in games of three the other two share what they lose.
- *Does it make a late raise a decision?* On a staged turn 12, yes. 20 fighters stand on 12 dead, 14 more are at home, 75 gold. Plain: two Hundred-Wicks and all 7 dead fit (28 gold).
  Dearer: 7 gold each, 49 for the seven, and after the two Hundred-Wicks the Plan says "Your 31 gold raises only 4". The turn then raised 4 for 28. Nobody has played it.
- *Does it push the Clans further under in duels?* No: 34% to 37%, and the Crown 56% to 52%. Both are inside luck at 60 games; one on one the price changes little.
- **Verdict:** filed, off. It would need a lower starting price to pay for the higher later one.

**About the "Problems" line.** The Procession's and the Unburied's two-seat rows, these and the ones committed earlier today, report 2 problems, and earlier versions of
this log didn't say so. They are one game (Clans first, seed 19) and a false alarm: the bench's hit point check compared armies by headcount, and in that game a Tallow Stag (10 hit
points) was merged out of an army in the same turn the Lamplighter (22) was merged in. The check now compares who is in the army; the game replays with none.

### Before the last merge (the 1221 game, land win on, guard off, seeds 1-60; before "one for each fighter who stays" and before Gleaners rose)

| | today | the Unburied | the Procession | band |
|---|---|---|---|---|
| Harvest's share, games of three / two seats | 2.8% / 2% | 24.0% / 15% | 23.7% / 15% | about 20% |
| wins Crown / Clans / Candlewake | 41.7 / 20.0 / 36.7 | 41.7 / 21.7 / 36.7 | 38.3 / 23.3 / 38.3 | 25-42% |
| two seats: Crown's / Clans' share against them | 42% / 37% | 35% / 36% | 42% / 37% | 40-60% |
| seeds 61-120: Crown / Clans / Candlewake | 38.3 / 18.3 / 43.3 | not run | 36.7 / 33.3 / 30.0 | 25-42% |

### Each design's Half-Death presets against Mother Tallow's (games of three, land win on, the same seeds 1-30)

| | today: Vigil | today: Moot | Procession: Vigil | Procession: Moot | Procession: Long Procession | Unburied: Moot |
|---|---|---|---|---|---|---|
| games (same seeds) | 30 | 30 | 30 | 30 | 30 | 30 |
| won | 15 (50%) | 8 (27%) | 11 (37%) | 8 (27%) | 9 (30%) | 10 (33%) |
| capital lost; median turn | 5; 19 | 13; 15 | 7; 17 | 12; 16.0 | 14; 20.0 | 11; 18 |
| first one out | 4 | 12 | 6 | 12 | 14 | 8 |
| regulars at turn 5 / 10 / 15 / 20 | 19 / 40 / 75 / 104 | 12 / 23 / 34 / 41 | 17 / 32 / 52 / 61 | 18 / 30 / 39 / 48 | 18 / 32 / 50 / 52 | 17 / 27 / 41 / 50 |
| provinces at turn 5 / 10 / 15 / 20 | 3.9 / 7.6 / 7.6 / 5.8 | 5.4 / 6.2 / 4.9 / 4.7 | 3.3 / 5.8 / 6.2 / 5.6 | 4.5 / 7.1 / 6.9 / 6.0 | 5.6 / 7.9 / 7.2 / 3.9 | 4.4 / 6.3 / 6.7 / 7.0 |
| income at turn 5 / 10 / 15 / 20 | 36 / 77 / 79 / 60 | 38 / 44 / 35 / 35 | 31 / 60 / 64 / 59 | 32 / 49 / 48 / 41 | 37 / 56 / 53 / 31 | 31 / 44 / 47 / 52 |
| armies at turn 5 / 10 / 15 / 20 | 3.8 / 8.7 / 14.1 / 16.2 | 4.1 / 7.6 / 9.9 / 9.5 | 3.0 / 6.3 / 10.3 / 11.2 | 3.9 / 7.0 / 8.3 / 10.3 | 4.9 / 8.8 / 12.5 / 9.6 | 4.1 / 6.7 / 9.5 / 10.3 |
| regulars in the capital at turn 5 / 10 / 15 / 20 | 7 / 9 / 24 / 40 | 3 / 7 / 9 / 13 | 7 / 12 / 13 / 17 | 2 / 6 / 7 / 9 | 2 / 5 / 9 / 30 | 2 / 7 / 6 / 14 |
| gold unspent at turn 5 / 10 / 15 / 20 | 39 / 81 / 86 / 74 | 42 / 47 / 37 / 43 | 36 / 64 / 70 / 72 | 34 / 51 / 53 / 48 | 41 / 58 / 60 / 38 | 35 / 47 / 50 / 57 |
| recruits a turn, turns 1-10 / 11-20 | 4.1 / 8.4 | 2.3 / 3.1 | 2.3 / 4.6 | 1.6 / 2.9 | 1.6 / 3.5 | 1.7 / 2.7 |
| gold spent on them a turn, turns 1-10 / 11-20 | 35 / 60 | 31 / 30 | 27 / 49 | 22 / 33 | 22 / 39 | 23 / 35 |
| ruler at home / with an army / alone / dead, turns 1-20 | 100% / 0% / 0% / 0% | 18% / 71% / 10% / 1% | 99% / 1% / 0% / 0% | 5% / 89% / 5% / 1% | 6% / 89% / 5% / 0% | 9% / 83% / 8% / 1% |
| ruler's deaths a game | 0.2 | 0.4 | 0.2 | 0.3 | 0.2 | 0.2 |
| ruler's deaths by turn 10, a game | 0.0 | 0.1 | 0.0 | 0.1 | 0.0 | 0.1 |
| battles over Free Holds by turn 10: fought, won | 5.0, 99% | 5.4, 98% | 3.8, 96% | 4.8, 98% | 6.1, 98% | 4.8, 97% |
| battles with rivals, turns 1-20: fought, won | 3.4, 41% | 2.9, 35% | 3.0, 45% | 3.0, 31% | 3.3, 27% | 3.6, 44% |
| ...of them with the ruler in it | 6% | 21% | 10% | 13% | 18% | 16% |
| Golden / Red Wake | 22 / 8 | 5 / 25 | 22 / 8 | 5 / 25 | 8 / 22 | 5 / 25 |
| Wickwardens in the host at turn 15 | 81% | 40% | 34% | 47% | 48% | 42% |

The rich build comes down (15 to 11); Half-Death's don't go up (8, 8 and 9; 10 under the Unburied). At 30 games, 11 against 8 is luck; 15 against 8 may not be.

### How they got there

1. **First drafts (free, and in the battle's own turn): failed.** Games of three: the Unburied 26 / 6 / 68 (34 games), the Procession 31 / 14 / 54
   (35), stopped early. Free soldiers on top of a full purse.
2. **Wickwardens off the list, and the dead rise only in a turn with no battle there: looked right, and wasn't.** Games of three, 60 each: Unburied
   45 / 23 / 30 at 21%, Procession 33 / 23 / 38 at 19% (28 / 22 / 40 on fresh seeds). **Two seats, 60 a pair: the Crown won 16% and 17%, the Clans 28% and
   25%.** A third player hides it: somebody else punishes a Candlewake that runs ahead.
3. **Taken apart in two seats** (the Unburied, 40 games each; Crown's / Clans' share):

   | version | Crown | Clans |
   |---|---|---|
   | nothing rises, Wickwardens not for sale | 65% | 72% |
   | the dead rise, Wickwardens for sale | 5% | 11% |
   | fewer rise (2, and 1 more with Half-Death) | 20% | 10% |

   So the shop's list costs them a lot, the raising gives back more, and a smaller raise doesn't change that. The price had to be on the body.
4. **4 gold a body, the dead fade everywhere, the Risen at today's pace:** the table above. (A cap on how many rise across the whole realm, the director's idea, wasn't
   needed once the price held both kinds of game, and wasn't tried.) The gold for the dead is gold not spent on the Hundred-Wick, so
   the share stays while the extra army goes.

30-game screens along the way moved by 10 points for changes that should have done the opposite; nothing here was decided on less than 60 games
except the drafts that failed by miles and the ablation above.

## The fresh players

Three agents that had never seen the game or its code, each playing from screenshots only. All three won.

| | version | game | ended | raised | the choice was real |
|---|---|---|---|---|---|
| [1](cloud-run-1222-harvest-player1.md) | free, the dead kept on the Wake | against the Crown, which never attacked | won, turn 13 | about 37 | early; "wore off" |
| [2](cloud-run-1222-harvest-player2.md) | 4 gold, fading everywhere | of three, 1221 build | won by land, turn 15 | about 42 for 168 gold | turns 2-5; thin 6-12; back 13-14 |
| [3](cloud-run-1222-harvest-player3.md) | **the final rule** (d550b59) | of three, ef4b5eb build | won by land, **turn 10** | 22 for 88 gold | turns 2-7; then faded |

- **They get it, fast.** All three could say what is special about the faction, and the third understood it before turn 1, from the build screen. "The faction is *keep fighting*
  against *stop and collect*."
- **Do they notice that standing still raises the dead?** Yes, by turn 2, from the crows on the map and the Plan's line.
- **Is the choice still real at turn 15?** Not answered: the third game was over on turn 10. The trend says no. The second player found it back on 13-14, for one big field.
- **Did the computer fight back?** Hardly. The hardest setting on the screen is Normal. The second player was raided from turn 8 on; the third was attacked once, on the last turn.
  Rivals bury what they happen to stand on.
- **What each one changed.** 1: the price and the fading. 2: "one for each fighter who stays", because one scout left behind raised as many as an army, and the Plan's line on
  what the dead cost. 3: that line counted an army as it stood before a split (it promised 4, 3 rose), and the Codex page "Fighting the Candlewake" told the
  old Harvest. Both are fixed; nobody has replayed the fix.
- **Not about this lane:** "Bring the other" leaves the ruler behind; "Merge all" cools a hot army without a warning first; the Plan's yellow numbered circles are never explained;
  map labels move under the pointer; a march tooltip the height of the window; Siege Rams invisible in an army's portraits.

## Replacement text for `design/CANDLEWAKE.md` (ready to paste; the design file is not touched)

Replaces the **Harvest** bullet and its sub-bullets in §4.2, if the Procession is taken:

> - **Harvest and the unburied.** Everyone who falls in a battle, whoever fought it, lies in the province where they fell, and the map shows how many
>   (public, like owners and marks). The Candlewake's own are spent wax and leave no body; nor do rulers or summoned creatures.
>   - **Rising.** In the wake step, where a Candlewake army ends a turn in which no battle was fought there, up to **4** of the dead rise, and no more
>     than one for each fighter who stayed there, at **4 gold** each, paid from what is left after recruiting. They join the lowest-numbered Candlewake army
>     there at its flame. Of those that rise together, one in every **3** rises as Gleaners, the rest as Wickwardens.
>   - **Harvest** (Half-Death): **2** more rise where it stands at ability ranks 1-2, **3** more at ranks 3-4. The Swelling (§6.3) adds 1.
>   - **Burying.** An army of anyone else that ends a turn there with no battle buries them all.
>   - **Fading.** The dead are gone after **3** turns. A new battle there starts the count again.
>   - **The line only rises.** Wickwardens and Gleaners can't be recruited. Gold buys the Hundred-Wick, candlebeasts, the Lamplighter, mages, engines,
>     forts, and the dead.

Also in the same file:
- §4.3, **Tallow Levy** (3): "one more of the dead rises each turn wherever your army raises them" in place of "Wickwardens cost 5".
- §9, band **W3**: "the dead raised from battlefields are 15-25% of the Candlewake's force, over all games" in place of 10-20% over Harvest-ruler games.
- The short version, *Rulers*: "**Harvest**: more of the dead rise where it stands."
- §6.1 and §6.3 (Hungry Gleaners, Red Gleaners) stay as written: Gleaners can't be bought, but one in three of the dead rises as one.

## What was not verified

- No person has played it. The third fresh player stopped at turn 10, so nobody has seen the final rule after that.
- The computer opponent barely contests the dead. A person who buries on purpose would weaken the faction, by how much is unknown.
- The Unburied and the Reaping were not measured on the final build, nor the Unburied with "one for each fighter who stays".
- Cap and fade were not re-tuned on the final build (why: under Measurements), and the price only upwards, as `procession_dear`.
- `procession_dear` was measured once, with one slope (1 per 10) and one starting price (4). No player, agent or person, has tried it.
- The measured tree is d550b59 (f63ac1b for `procession_dear`). What changed since for the plain Procession is words on screens, the bench's own check and the land lane's
  final merge; the first 10 games of three and 40 duels replay the same.
- W1, W2, W4 and W5 were read but not tuned: guttering (W2) and game length (W5) miss their bands, today's game included.
- The pictures come from a software renderer on a staged board.
