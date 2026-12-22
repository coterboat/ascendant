# Ticket 15: arriving at your own fort. The options, measured (nothing built)

Written 12-17 on main (b96837c). No rule was changed for this page. The numbers come from `tools/balance/own_fort_arrival.gd`
(added with this page; it stages the cases and plays them with the real rules and real battles).

## The recommendation

**Keep the rule as it is since 12-11. Build nothing more.**

- The rule you chose on 12-11 already fixed what players kept losing armies to. A Crown army of 17 walking home, a Clans army of 17 arriving:
  alone it won 17% of the time and lost 15 of 17 (round 11's number exactly). With a garrison of 10 beside it, it wins every time
  and loses 4 of 27.
- Letting the army go inside instead would add about 2 points, unless the rival is foolish enough to storm. It would change
  resolution again and move the records again.
- One small gap is left: a fort with nobody inside. It came up once in 60 computer games. Not worth a rule.
- One thing does need your word: the 12-11 rule moved two recorded two-player games, and nobody saw it (see "What it already cost").

## What the rule does today

Read from the code and checked by staging it (`-- --show`).

1. **Who is inside.** The garrison is the owner's armies that did not move this turn. An army of the owner that arrived this turn
   is outside the walls. `rules/siege_rules.gd:105` (`garrison`), `:117` (`outside`).
2. **Your army arrives, no enemy there or coming.** No battle. It is part of the garrison from the next turn.
3. **Your army arrives, a garrison is inside, an enemy is there or arrives too.** One battle in the open. The whole garrison comes
   out and fights beside the arriving army, your ruler's army too. The garrison keeps +2 cover. The arriving army gets none. Nobody
   gets walls or ground. It is the same whether the fort was besieged already (a relief) or not (round 11's case).
   `rules/siege_rules.gd:571-585` (`next_battle`, why `relief_sally`), cover at `:685`, `data/forts.gd:33`.
4. **If that battle is lost, everything in it is lost**, the garrison too, and the fort falls the same turn. No storm follows a
   won one. `rules/siege_rules.gd:566-570` (the comment), `rules/turn_resolver.gd:1009-1022` (`_fort_battles`).
5. **Your army arrives, nobody is inside, an enemy arrives too.** They meet "before the empty fort", in the open. No cover, no
   walls. This is the one case where an army still fights alone at its own fort. `rules/siege_rules.gd:558-565` (why `empty`).
6. **The walls are already down.** The arriving army fights beside the garrison at the breach. `rules/siege_rules.gd:553-556`.
7. **Sally ticks tied to a relief** are still accepted and change nothing. `ui/orders_controller.gd:63`, `ai/ai_sieges.gd:223`.

`design/M3C_SIEGES.md` §3.1, §3.6 and §3.9 still describe the old rule (the relief fights alone). Not edited: that file is yours.

## What players saw, and what the card says now

Rounds 8 to 11, under the old rule: a relief of 8 wiped outside the Long Vigil (round 8); 23 lost for 3 (round 9); a 17-army walking
home lost 15 of 17, and 43 into Ashgate were forecast "arrives alone, outside walls ... all 43 fall" (round 11). The card said so
each time. Players marched anyway. No newcomer round has been played since the 12-11 rule.

Staged today (a keep, an army of 17 marching in, a Clans army of 17 next door):

| case | the card, before the order | what happened |
|---|---|---|
| garrison 10, not besieged, rival arrives too | "Stonegate: garrison fights with you / if the Clans' army (~17) comes: / likely win 24/24 · ~4 of 27 fighters fall" | one battle, `relief_sally`; won; 4 of 27 fell |
| garrison 10, besieged (a relief) | "Stonegate: relieve the siege / your garrison comes out with you / likely win 24/24 · ~4 of 27 fighters fall" | the same battle; won; 4 of 27 fell |
| nobody inside, rival arrives too | "Stonegate: your own keep, but not safe / if the Clans' army (~17) comes: / likely loss · won 3 of 24 test battles" | one battle, `empty`; lost; all 17 gone, the fort taken |

The long forecast says the same in a paragraph (`rules/forecast.gd:102-105`, `:487`, `:541`, `:545`; the card is
`ui/cards/move_glance.gd:174`, `:213-229`).

## The options

"Held" is how often the home side still owns the fort when the fighting is over. "Lost" is the share of the home side's fighters
that fell (the arriving army and the garrison together). Each row pools arriving armies of 8, 17, 24 and 43, a rival the same size
and one half again as big, three fort levels, and both the Crown and the Clans at home: 60 seeds a cell.

### With a garrison inside (10 or 20 fighters)

| option | what is played | held | lost |
|---|---|---|---|
| before 12-11 | the army fights alone outside (the garrison stays in) | army wins 25% | 83% of the army |
| **A. today** | the garrison comes out beside it | **84%** | **32%** |
| B. goes inside, the rival storms next turn | everyone behind the walls | 94% | 18% |
| B. goes inside, the rival waits for the breach | everyone with cover, walls down | 86% | 29% |
| B. goes inside, you sally next turn | everyone with cover | 87% | 28% |
| C. held back, the rival storms the garrison | the garrison alone behind the walls | 36% | 25% (the army lives) |
| C. held back, you relieve next turn | today's battle, one turn later | 84% | 31% |

Split by the rival's size, today's rule (A): a rival the same size as the arriving army, held 99%, lost 13%. A rival half again as
big, held 70%, lost 50%. Before 12-11 the army alone won 50% and 0.2% of those.

Split by fort, B if the rival storms: palisade 87%, keep 97%, citadel 98% (today 84% at each: the level changes nothing in the
open). A palisade's walls are down the turn a rival of 20 or more arrives, so there the storm is the battle at the breach.

### With nobody inside

| option | what is played | held | lost |
|---|---|---|---|
| **A. today** | the army meets the rival before the empty fort | **25%** | **83%** |
| D. gets inside first, the rival storms next turn | the army behind the walls | 48% (palisade 38, keep 52, citadel 54) | 63% |
| D. gets inside first, the rival waits for the breach | the army with cover | 32% | 78% |
| C. held back | the rival walks in | 0% | 0% (the army lives, the fort is gone) |

### How often it comes up

60 computer-against-computer games, Crown against Clans, every system on, up to 40 turns (1391 turns, 267 battles at forts):

| what happened | battles | games with one | the owner won |
|---|---|---|---|
| marched into its own fort with a garrison, a rival arrived too | 12 | 11 of 60 | 8 |
| relieved its own besieged fort | 5 | 5 of 60 | 5 |
| marched into its own fort with nobody inside, a rival arrived too | 1 | 1 of 60 | 0 |

### A. Keep as is (my pick)

- **What the player lives through.** "March into my fort" now means "the garrison fights with me". The card says so with the
  odds. An even fight is won almost every time. Against a much bigger rival you can still lose everything there, fort included.
- **Cost.** None. No rule change, no re-record, no AI work.
- **Risk.** A first-evening player may still expect to be behind the walls. Not tested with newcomers since 12-11.

### B. The army goes inside (the ticket's first idea on 12-10)

- **What the player lives through.** The army walks in and the gate shuts. No battle that turn. The rival must storm the walls or
  sit and wait for them to fall. This is what "go inside" means to a newcomer.
- **What it is worth.** Only the walls, and only if the rival storms: 94% against 84%. A rival that waits gets the same fight a few
  turns later, at 86%. A rival that reads its own odds will not storm, so in play the gain is nearer the 2 points than the 10.
- **Cost.** A resolution change. The three-way records and the two-player byte gate move again (re-record with proof). The
  computer must learn it: its plans count a recalled army as meeting the attacker outside (`ai/ai_player.gd:745`, `:841`). Relief of a fort
  already besieged would have to stay as it is, or a besieged fort could be reinforced for free. Sieges get longer; game length
  (ticket 11) may grow.

### C. An order the player chooses ("Relieve" or "Enter only if no enemy arrives")

- **What the player lives through.** A second button on the march. The safe one keeps the army next door if a rival turns up.
- **What it is worth.** The army is never lost that turn. But the garrison is then on its own: stormed, it holds 36% of the time.
  If you march in the next turn you get today's battle anyway (84%). With nobody inside, the fort is simply lost.
- **Cost.** A new order type, a new control, a new thing to explain. Resolution changes wherever the safe order is used; if it is
  the default, every record with such a march moves. The computer needs a rule for picking.

### D. Only the empty fort: the army gets inside first

- **What the player lives through.** Marching into your own empty keep puts you behind its walls, even if a rival arrives.
- **What it is worth.** Held 48% instead of 25% if the rival storms, 32% if it waits. It happened once in 60 computer games.
- **Cost.** A resolution change for a rare case. Records with that case move. Small, but it makes two rules out of one ("alone
  you get in; with a garrison everyone comes out"), which is harder to explain than what it saves.

## What it already cost (found while doing ticket 09)

The 12-11 rule (32ed9d9) moved two recorded two-player games: `none_sieges_crown_first` from turn 10 and
`magic_sieges_clans_first` on turn 12 of `tests/fixtures/cw0_legacy_digests.json`. Its commit said no two-player record moved; the
test replayed only 3 turns then. The fixture is untouched. It needs your word to be re-recorded (ticket 09's file has the line).

## Still yours from 12-11 (the run log's a to f), with what these numbers say

- **a. Also when the fort is not besieged yet:** 12 of the 17 battles in the computer's games were this kind. Keeping it matters.
- **c. A lost battle takes the garrison and the fort:** against a rival half again as big, the fort is held 70% and half the
  fighters fall. Under the old rule the army alone lost nearly always, and the garrison left behind held 27% if stormed.
- **b, d, e, f** (the ruler comes out too; no storm after; the sally tick; the Clans' balance): not measured here.

## Not measured

- **People.** No playtest. Whether a newcomer now reads the card and expects what happens is unknown.
- **The rival's choice.** In B, C and D the rival's next move was scripted (storm, wait, or nothing). What the computer would
  really do under a new rule was not played.
- **Whole games under B, C or D.** No win rates, no game length, no balance bands. Only the staged turns.
- **After the siege begins.** Lost income, blocked recruits, a second relief, the rival bringing more: not played.
- **Other pieces.** No rulers, commanders, engines, magic or Candlewake in the staged armies. Armies were an even mix of each
  faction's three units. At equal numbers the Clans' mix is the stronger (17 against 17 in the open: the Crown wins 3 of 24),
  so both factions were played at home and pooled.
- **Ground.** Palisade and keep at Stonegate (hills), citadel at the capital (plains). Ground only counts in a storm.
- **A citadel and a rival under 10.** Its walls last longer than the 8 turns played; those games count as held.
- **Whether rounds 8 to 11's lost armies had a garrison behind them.** The round notes do not say for every case.
- **Games of three, and how often people (not the computer) walk into this.**

## To run it again

    godot --headless --path . -s tools/balance/own_fort_arrival.gd -- --show
    godot --headless --path . -s tools/balance/own_fort_arrival.gd -- --seeds 60
    godot --headless --path . -s tools/balance/own_fort_arrival.gd -- --seeds 60 --home beasts
    godot --headless --path . -s tools/balance/own_fort_arrival.gd -- --games 60

The measurement prints one `csv,` line per cell (51,840 staged games in all; about 7 minutes a faction). The last line counts
staging faults: 0 in both runs.

playtest: none (a rule question for the owner)
