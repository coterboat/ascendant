# 30 December: why the Clans fell behind, and an economy for each people

Alex asked for "something clear", not fine balance: what makes the Clans fall behind, and what makes the others win. Then: the Clans "should
be encouraged to raid and fight as much as possible to earn money", and the Crown is "a traditional 4x late game faction who's going to get
strong by holding land for a long time and slowly building up their economy".

Four runs, computer against computer, three seats, the same 30 seeds on each of Noonfork, Highnoon and Long March. With 90 games a win count
can be off by about 9 either way from luck alone; with 30, by about 5. Ledger labels are in `balance-ledger/ledger.jsonl`.

| wins of 90 | Crown | Clans | Candlewake | nobody |
|---|---|---|---|---|
| short trees | 33 | 26 | 19 | 12 |
| two-track trees (what a new game plays) | 38 | 17 | 24 | 11 |
| two-track trees, economy by people | 31 | 34 | 16 | 9 |

By map, Crown / Clans / Candlewake:

| | Noonfork | Highnoon | Long March |
|---|---|---|---|
| short trees | 9 / 11 / 5 | 12 / 8 / 7 | 12 / 7 / 7 |
| two-track trees | 12 / 7 / 7 | 12 / 6 / 9 | 14 / 4 / 8 |
| economy by people | 5 / 15 / 7 | 11 / 12 / 3 | 15 / 7 / 6 |

## What held the Clans back

- **Gold.** They take land fastest (4.0 provinces on turn 3 against the Crown's 3.2), then stall when the free land runs out, about turn 10 to 12.
  By turn 20 they earned 49 a turn against the Crown's 82, with either set of trees.
- **Nothing paid them to fight.** They fought rivals no more often than anyone else. Raid pay was on one of their four roads.
- **The two-track trees suit them less.** 26 wins became 17, on every map; most of it is Beast-God Unbound (11 of 30 to 4). It is not gold and not
  research speed, both of which hardly moved. The cause is not found.

## What carried the Crown

- Heavy Tithes (2 more gold a province): 49% with it, 30% without. The Clans have no ruler with it.
- It was also the *fast* winner, the reverse of what Alex wants: see the next table.

## The new economy (New game, "Economy: by people"; its two rules gave way to Prosperity, below)

On in every new game since the evening of 30 December (Alex: "Turn it on for all"): the New game screen, Quick start and the guided first games.
"Same for all" is still a pick; older saves and their rematches keep what they had.

- **Clans, Plunder:** a province captured pays one turn's income from neutral land and two from a rival who held it at least 3 turns; a battle won
  pays 10% of what the beaten cost to hire.
- **Crown, Settled Land:** a province pays 2 less when new, nothing extra after 4 turns, then 1, 2 and 3 more after 8, 12 and 16. Losing it starts the
  count again, unless it is retaken within 2 turns. The capital never changes.
- **Candlewake:** unchanged. Their economy is a note for later (`design-notes/candlewake-economy-1230.md`).

The first numbers (3 turns' income, 20%, 3 less, steps of 5 turns) gave the Clans 17 of 30 on Noonfork and the Crown 6. They were changed once, to these.

Who wins, by how long the game ran:

| wins | by turn 25 | turns 26 to 40 | after turn 40 |
|---|---|---|---|
| before: Crown / Clans / Candlewake | 11 / 3 / 4 | 23 / 10 / 11 | 4 / 4 / 9 |
| after: Crown / Clans / Candlewake | 2 / 12 / 4 | 17 / 8 / 7 | 12 / 14 / 5 |

So the Clans are now the early threat and the Crown wins later. The Crown's income on turn 40 is 113 (101 before); the Clans' is 80 (69 before).
The Clans meet rivals in battle on 32% of their turns (27% before).

## Duels, Crown against Clans (60 each way on The Twin Isle, the same seeds)

| | Crown | Clans | median length |
|---|---|---|---|
| without it | 36 | 23 | 20.5 turns |
| economy by people | 28 | 32 | 21.5 turns |
| prosperity | 27 | 32 | 19 turns |

One game without it had no winner. As with three seats the Clans win more of the short games (21 of 35 by turn 25; 16 of 39 before) and the Crown
more of those of 26 to 40 turns (12 of 19). At turn 20 the Clans hold more land and gold than the Crown, which was the other way round.

## Prosperity (later the same evening)

Alex: a raid should "knock it back a few steps"; the Clans "basically be like a devouring horde almost"; "it should probably go down to a set limit";
fighting should be "their primary source". `rules/prosperity_rules.gd` takes the place of Plunder and Settled Land in "Economy: by people". Games saved
with those two play on with them.

- **Every province** has a prosperity from 0 to 5: 2 to begin with, a point more every 5 turns nobody takes it, up to 3. It is on the province card, on
  the map in the Income view (key 2, green dots) and in the march forecast.
- **The Crown** grows its land on to 5. Each province away from the capital pays 3, 2 or 1 less at 0, 1 and 2, and 1, 2 or 3 more at 3, 4 and 5.
- **The Clans** take 2 points at once when they capture a province and one each turn they hold it, down to 1. Every point is 20 gold. Held land pays them
  40% of its base income, and a battle won pays 35% of what the beaten cost to hire.
- **Retaken land** keeps what is left and grows again. **Candlewake:** paid as before.

Where the Clans' gold comes from, over the same 12 games:

| | before | first numbers (12 gold a point, land 50%, battles 25%) | now |
|---|---|---|---|
| fighting and eating | 16% | 38% | **48%** |
| land they hold, capital apart | 69% | 41% | 33% |
| their capital | 16% | 21% | 19% |
| gold a turn: turns 1–10 / 11–20 / 21 on | 42 / 73 / 97 | 40 / 50 / 70 | 43 / 54 / 82 |

Who wins, 90 games of three:

| | Crown | Clans | Candlewake | nobody |
|---|---|---|---|---|
| Plunder and Settled Land | 31 | 34 | 16 | 9 |
| **Prosperity** | **38** | **26** | **15** | **11** |
| Noonfork / Highnoon / Long March | 6 / 14 / 18 | 11 / 8 / 7 | 9 / 2 / 4 | 4 / 6 / 1 |

Ninety games are good to about 10 either way, so the swing from Clans to Crown is a lean and not a proof. Where it comes from is plain, though: the Clans'
steady income stands still (29 gold on turn 10, 31 on turn 20, 40 on turn 30) while the Crown's goes 61, 95, 106. They eat what is near and then
there is nothing to eat. `design-notes/clan-dens-1230.md` is the idea for it. No rule was broken in any game.

## With dens and landmarks (30 December, evening)

The build as it plays now: dens with their refills, landmarks on, the Candlewake on the Procession. 90 games each, the same seeds, three maps.

| numbers | Crown | Clans | Candlewake | Noonfork Cr/Cl/Ca | Highnoon | Long March |
|---|---|---|---|---|---|---|
| as before (held land pays 40%, 20 gold a point, 3 pays +1) | 59% | 21% | 12% | 53/27/10 | 60/20/13 | 63/17/13 |
| 60%, 25 gold, the Crown paid extra only from 4 up | 40% | 48% | 7% | 47/40/7 | 20/77/3 | 53/27/10 |
| **50%, 25 gold, the same for the Crown: in the game** | **39%** | **39%** | **12%** | 50/33/10 | 13/60/7 | 53/23/20 |

- Dens did not feed the Clans enough by themselves: their income stood at 28 to 30 gold from turn 10 to 25 while the Crown's went from 59 to 107.
- **Level overall, not on each map.** The Clans are too strong on Highnoon and the Crown on Long March. Ninety games are good to about 10 either way, 30 to about 17.
- **The Candlewake are weak in all three.** They have no living of their own yet: `design-notes/candlewake-economy-1230.md`.
- No rule was broken in any of the 270 games. No duels were played on these numbers.

## Not settled

- **Small maps favour the Clans, big ones the Crown.** 15 of 30 on Noonfork, 15 of 30 for the Crown on Long March.
- **The Candlewake pay for it:** 24 wins to 16, 3 of 30 on Highnoon. They are the one people without a living of their own.
- **The Warrior King is a poor Crown ruler** in every run (6, 10 and 4 of 33).
- The Clans are knocked out about as often as before (35 of 90, was 39): they win more, they don't die less.

Reruns: `python3 tools/balance/check.py check --rules "ASCENDANT_LEDMARCH=1 ASCENDANT_OFFICERS=1 ASCENDANT_PACE=standard ASCENDANT_RESEARCH=tracks
ASCENDANT_LIVELIHOODS=on" --maps noonfork,highnoon,longmarch --no-stop`.
