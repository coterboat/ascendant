# Cloud run 2026-12-22: the Candlewake's harvest, back at the drawing board

Branch `claude/ascendant-harvest-1222`, from `claude/ascendant-ai-1217` c5422b6. Every number is against that commit, without the
land-share win and with the capital guard off (the sister lane `claude/ascendant-landwin-1222` has those).

## Pictures (`docs/cloud-run-1222-harvest-shots/`)

One staged battle at Deepwood (nine Crown fighters against the start army, a second army and Half-Death), resolved with the same orders and
the same dice under each rule, so what differs is the design. Staged for the picture, not a game as played; first-draft numbers. Made by
`tools/shots/harvest_shots.gd` and `harvest_pairs.py`. The white dots are this box's software renderer's trees.

| picture | shows | what is still wrong |
|---|---|---|
| `1_today_vs_reaping.jpg` | two rise today, nine under the Reaping | nothing on the map says it happened: only the army is bigger |
| `2_today_vs_unburied.jpg` | five rise, four stay: the crow chip and the card's line | the chip is small at whole-map zoom, and the raise itself has no picture on the board |
| `3_today_vs_procession.jpg` | the recruit list: Wickwardens and Gleaners greyed out | the greyed buttons still show a price, and the reason is only on hover |
| `4_unburied_raise.jpg` | the army stays a turn and raises the last four | the card doesn't warn that staying costs a flame (the march forecast does) |
| `5_unburied_burial.jpg` | the Crown's card says how to bury; a turn later the field is clear | burying is automatic, so a player may do it without knowing (the corner plaque is wrong: the seat was swapped for the picture) |

## HANDOFF (kept current)

- Baseline traced; three designs built behind `GameState.harvest` (`""` = the game as it ships), being measured. See "How it is built".

## For Alex

(written when the numbers are in)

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
- **Numbers (as first built):** 3 rise a turn in a province, 1 or 2 more where Half-Death stands; gone after 4 turns in the open.
- **You decide:** stay a turn to raise the rest and let the flame drop, or march on hot and leave them; whose war to walk behind; whether
  to give battle on your own Wake, where the dead keep.
- **The enemy can:** stand a turn and bury them, fight away from the Candlewake's land, or hold the field after a win.
- **Costs elsewhere:** Harvest stops being only Half-Death's (it becomes "more where it stands"), so Mother Tallow's games have it too.

### 2. The Procession (they can't recruit, only raise) - PROTOTYPED as `procession`
- **Fantasy:** nobody enlists in this army. Every soldier in the line is somebody who died.
- **Rule:** card 1, and Wickwardens and Gleaners can't be bought at all. Gold buys only the great bodies (the Hundred-Wick, the
  candlebeasts), the Lamplighter, mages, engines and forts. Their own Deep Wake gives up its dead sooner, so there is always a trickle.
- **Turn 1:** the start army (2 Wickwardens, Gleaners, the Hundred-Wick, the Lamplighter) is all the line there is; gold goes on one
  Hundred-Wick or beasts, and the first Free Hold is the first graveyard.
- **Numbers (as first built):** card 1's, and the Risen every 2 turns a Deep Wake province instead of 5.
- **You decide:** card 1's choices, with real hunger behind them: a quiet turn is a turn the line doesn't grow.
- **The enemy can:** starve them: bury, and refuse battle.
- **Costs elsewhere:** Tallow Levy (cheaper Wickwardens) does nothing and needs a new effect.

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

(tables)

## What was not verified

(kept as it goes)
