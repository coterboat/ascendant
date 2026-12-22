# Cloud run 2026-12-22: the Candlewake's harvest, back at the drawing board

Branch `claude/ascendant-harvest-1222`, from `claude/ascendant-ai-1217` c5422b6. `claude/ascendant-1221` (2fcadc0) was merged in
at the end of the run. **The headline numbers are on the merged game, with its win by land on and the capital guard off.** Older tables say so.

## Pictures (`docs/cloud-run-1222-harvest-shots/`)

One staged battle at Deepwood (nine Crown fighters against the start army, a second army and Half-Death), resolved with the same orders and
the same dice under each rule, so what differs is the design. Staged for the picture, not a game as played; the numbers are the designs' last ones. Made by
`tools/shots/harvest_shots.gd` and `harvest_pairs.py`. The white dots are this box's software renderer's trees.

| picture | shows | what is still wrong |
|---|---|---|
| `1_today_vs_reaping.jpg` | two rise today, nine under the Reaping | nothing on the map says it happened: only the army is bigger |
| `2_today_vs_unburied.jpg` | nine dead lie there, and the card says what a quiet turn raises and costs | the card needs six lines to say it, and pushes the armies off the bottom |
| `3_today_vs_procession.jpg` | the recruit list: Wickwardens and Gleaners say "they only rise", with no price | two dead rows sit at the top of the list all game |
| `4_procession_raise.jpg` | the army stays a quiet turn: seven rise for 28 gold, two as Gleaners; the map says "7 rose" beside "2 dead" | the mark is a small word and icon, not a moment: no crows lift, nobody stands up |
| `5_procession_burial.jpg` | the Crown's card says how to bury; a turn later the map says "9 buried" | burying is automatic, so a player may do it without knowing (the corner plaque says "vs Aurel Crown" because the seat was swapped for the picture) |
| `6_chart.jpg` | the designs' shares and win rates, games of three and one on one | the shaded 15-25 is this lane's reading of "about 20%" |

## HANDOFF (kept current)

- **Done:** the diagnosis, eight cards, three designs behind `GameState.harvest` (`""` = the game as it ships), the measurements, the player's report, the
  replacement text. The recommended design is `procession` as it stands in `data/dead.gd`.
- **Next, if it is a yes:** a person or a fresh agent plays the final version; the Plan says what standing still raises; Gleaner upgrades; then measure
  it together with the sister lane's land-share win and guard.
- **Bench rows:** `docs/bench-1222/`. Tools: `host_trace.gd/.py` (where the host comes from), `kits.py` (builds on the same seeds), `harvest_chart.py`,
  `tools/shots/harvest_shots.gd`. Run a design with `ASCENDANT_HARVEST=procession tools/autoplay/bench.sh OUT 3w pairs`.
- **Trap:** games of three alone passed a design that lost two-seat games 17 to 83. Always run both.

## For Alex

**The recommendation, in five lines.**
1. Take **the Procession**: your corpses that stay on the map, plus your "they can't recruit, only raise".
2. Wickwardens and Gleaners can't be bought. The fallen of every battle lie where they fell; stand there a quiet turn and up to 4 rise, 4 gold each.
3. An enemy who stands there a quiet turn buries them, and after 3 turns they are gone.
4. It makes 24% of the army in games of three and 15% one on one (today 3% and 2%), and it leaves everybody's win rate about where it is today.
5. It is off. To try it: New game, tick Candlewake, set "Harvest: the Procession".

**Your calls.** (a) The Procession, yes or no; the text for CANDLEWAKE.md is ready below. (b) Gleaners can't be bought under it, so two of their upgrades
(Hungry Gleaners, Red Gleaners) need new targets, or Gleaners go back on the list. (c) Whether 4 gold a body feels right in your hands: free was far too
strong one on one, and a player who tried the free version said the choice wore off by mid-game.

**The alternatives.** *The Unburied* is the same idea with Gleaners still for sale: as good in games of three, a little too strong one on one. *The Reaping* (simply
more after a battle) reached 12% on its first try, but it gives the player nothing to decide.

**Your question about Mother Tallow:** in games of three her preset wins because it is rich, not because of her: swap Half-Death into her chair and it wins as often.
One on one it isn't the better build at all (19 of 34 today, against the Harvest Moot's 34 of 52). **Heavy Tithes and Tallow Levy** need no extra cost if you take the
Procession, because Tallow Levy then stops selling cheap soldiers and her lead shrinks to 11 wins against 8 and 9. If you don't take it, the lead stays (15 against 8).

**Still coming:** a second fresh player is trying this final version in a game of three; nobody but the computer has finished a game with it yet.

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
- **Numbers (as measured last):** card 1's rule, 4 a turn, 2 or 3 more where Half-Death stands, 4 gold each. The Risen stay at today's pace.
- **You decide:** card 1's choices, with real hunger behind them: a quiet turn is a turn the line doesn't grow.
- **The enemy can:** starve them: bury, and refuse battle.
- **Costs elsewhere:** Tallow Levy's cheaper Wickwardens mean nothing, so it raises one more a turn instead. Hungry Gleaners and the Red Wake's Red
  Gleaners lose most of their point, since Gleaners can't be bought: not solved here.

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

Against c5422b6 (no land-share win, no capital guard), computer at Normal in every seat, every system on. Sixty games move a win rate about
6 points by chance, thirty about 9.

### The designs as they stand (`data/dead.gd`), on the merged game

Games of three with the win by land on, seeds 1-60; two seats 60 games a pair. The merge doesn't touch two-seat games: today's came out the same, and 30 of 30
Procession games replayed after it were identical, so the rest of the Procession's row, and part of the Unburied's, is from before it.

| | today | the Unburied | **the Procession** | band |
|---|---|---|---|---|
| Harvest's share, games of three | 2.8% | 24.0% | **23.7%** | about 20% |
| ...where Half-Death leads / Mother Tallow | 4.3 / 0 | 26.7 / 16.9 | 27.4 / 15.6 | |
| Harvest's share, two seats | 2% | 15% | **15%** | |
| wins Crown / Clans / Candlewake | 41.7 / 20.0 / 36.7 | 41.7 / 21.7 / 36.7 | **38.3 / 23.3 / 38.3** | 25-42% |
| wins by seat 1 / 2 / 3 | 26.7 / 36.7 / 35.0 | 38.3 / 36.7 / 25.0 | 45.0 / 30.0 / 25.0 | 25-42% |
| Candlewake wins: Half-Death of 42 / Mother Tallow of 18 | 12 / 10 | 16 / 6 | 16 / 7 | |
| draws / unfinished; median length | 1 / 0; 22 | 0 / 0; 23 | 0 / 0; 22.5 | |
| two seats: Crown's share against them | 42% | 35% | **42%** | 40-60% |
| two seats: Clans' share against them | 37% | 36% | **37%** | 40-60% |
| fresh seeds 61-120: Crown / Clans / Candlewake | 38.3 / 18.3 / 43.3 (1221's own rows) | not run | **36.7 / 33.3 / 30.0**, share 23.7% | 25-42% |

The Clans sit under both floors in all three columns, today's included. Seat 1 at 45% is out of its band.

**How far the land win moved them** (games of three, seeds 1-60, before the merge and after): today 42 / 23 / 33 to 42 / 20 / 37; the Unburied 45 / 30 / 20 to 42 / 22 / 37; the
Procession 48 / 20 / 28 to 38 / 23 / 38. Shares went from 17% to 24%, games from about 31 turns to 22: a shorter game has fewer late recruits in it, and both designs
raise most in the first half. Before the merge the Procession had 37 / 32 / 28 and 19.5% on seeds 61-120.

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

## The fresh player (`docs/cloud-run-1222-harvest-player1.md`)

An agent that had never seen the code played the Procession (step 2's version: free, and the dead kept on the Wake) as Half-Death against the
Crown computer, Twin Isle, and won on turn 13. One game, and the Crown never attacked, so it says nothing about the faction under pressure.

- **It felt like the faction.** Asked what is special: "you can't buy basic troops; they rise from battlefields... who stands still, and where." It clicked
  on turn 2, from the chip on the map. The best moment was sending three weak fighters back for the dead while the host marched on.
- **It wore off.** "Once the dead keep forever and land makes its own troops", there was no hurry and no price. About 37 soldiers rose, and 341 gold was
  left unspent. That is the same fault the two-seat bench found, and step 4 is the answer to both. **Nobody has played step 4's version yet.**
- **Not shown where the decision is made.** The army card now says what staying raises and costs. The Plan still doesn't.
- Not about this lane: a march tooltip the height of the window; Siege Rams invisible in an army's portraits; a breach forecast of 6 lost where 16 fell.

## Replacement text for `design/CANDLEWAKE.md` (ready to paste; the design file is not touched)

Replaces the **Harvest** bullet and its sub-bullets in §4.2, if the Procession is taken:

> - **Harvest and the unburied.** Everyone who falls in a battle, whoever fought it, lies in the province where they fell, and the map shows how many
>   (public, like owners and marks). The Candlewake's own are spent wax and leave no body; nor do rulers or summoned creatures.
>   - **Rising.** In the wake step, where a Candlewake army ends a turn in which no battle was fought there, up to **4** of the dead rise as Wickwardens,
>     at **4 gold** each, paid from what is left after recruiting. They join the lowest-numbered Candlewake army there at its flame.
>   - **Harvest** (Half-Death): **2** more rise where it stands at ability ranks 1-2, **3** more at ranks 3-4. The Swelling (§6.3) adds 1.
>   - **Burying.** An army of anyone else that ends a turn there with no battle buries them all.
>   - **Fading.** The dead are gone after **3** turns. A new battle there starts the count again.
>   - **The line only rises.** Wickwardens and Gleaners can't be recruited. Gold buys the Hundred-Wick, candlebeasts, the Lamplighter, mages, engines,
>     forts, and the dead.

Also in the same file:
- §4.3, **Tallow Levy** (3): "one more of the dead rises each turn wherever your army raises them" in place of "Wickwardens cost 5".
- §9, band **W3**: "the dead raised from battlefields are 15-25% of the Candlewake's force, over all games" in place of 10-20% over Harvest-ruler games.
- The short version, *Rulers*: "**Harvest**: more of the dead rise where it stands."
- §6.1 and §6.3 (Hungry Gleaners, Red Gleaners) need a decision: the units they improve can no longer be bought.

## What was not verified

- Nobody, person or agent, has played the final version (4 gold, fading everywhere). Only the computer has.
- The Reaping was measured once, as first drafted, in games of three only, before the merge; so it is left off the chart.
- The Unburied has no fresh seeds on the merged game.
- Rivals bury the dead only when they happen to stand there, or stay for 4 or more with a Candlewake army near. Whether a person would bury far more is unknown,
  and it would weaken the faction.
- The capital guard was off in every game, and the land-win lane's own head (ef4b5eb: the computer playing for land, the guard on in games of three) isn't merged here;
  these numbers will move again on it.
- W1, W2, W4 and W5 were read but not tuned: guttering (W2) misses its band today and still does.
- The pictures come from a software renderer on a staged board.
