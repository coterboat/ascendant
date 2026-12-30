# Prosperity: one number the Crown builds and the Clans eat (30 December)

**The first version is built** (Alex, 30 December: "Build prosperity"): `rules/prosperity_rules.gd`, part of "Economy: by people". What it does and what
the games said is in `docs/cloud-run-1230-economy.md`, "Prosperity". This note keeps the idea and what is left for later.

Marks: **[Alex, typed]** is his own message. **[call]** was heard on a voice call and nobody has checked it. **[proposal]** is Claude's.

## The idea

- Land has a prosperity rating that grows over time. The Crown is its main user, not the only one. [call]
- A raid **knocks it back a few steps**, it doesn't wipe it. [Alex, typed]
- The Clans are "a devouring horde almost": they invade a region with, say, 5 prosperity, next turn it is 3, and it falls every turn they hold
  it. [Alex, typed]
- It falls **to a set limit**, not to nothing. "They're not like a complete doomsday faction, so they would still have some level of income", but
  fighting stays their primary source. [Alex, typed]
- Gold should buy more than units: spend now for a richer later and trust the troops you have. Granaries (prosperity grows faster), in time roads
  between provinces. No copy of Dominions' population. [call]

## What the game did before it

- Settled Land is already a hidden prosperity: the Crown's provinces go from 2 less to 3 more gold over 16 turns (`rules/livelihood_rules.gd`).
  Losing one sets it back to the start, unless it is retaken within 2 turns.
- The Clans are paid for held land like everyone, and on top of it for captures (Plunder) and won battles (Spoils). Nothing drains.
- **Fighting is not their main living yet.** Over 12 games, 16% of the Clans' gold came from fighting (plunder 8, won battles 3, the raid pay of their
  roads 5) and 84% from land they hold, their capital included. To be what Alex describes, that has to turn round.
- Two older sketches point the same way: "raze and move on" (`docs/cloud-run-1223-ai.md`, question 5) and the Raid Road, "you take, move on, and do
  not garrison" (`tech-trees-1222.md`).

## The smallest version worth playing [proposal, built]

One number, 0 to 5, on every province, shown on the map and the province card. It replaces Settled Land rather than joining it.

| | |
|---|---|
| The Crown | their land gains a point every few turns and pays by the point |
| The Clans take a province | it loses 2 points at once, then 1 a turn, down to 1. **Every point eaten pays them gold.** At 1 it pays a little and no more |
| Anyone retakes it | it keeps what is left and grows again from there, if they are a people who build |
| The Candlewake | not touched by it; their economy is its own note |

- The Clans' ordinary income from held land comes down by about what eating pays, so the total stays near today's and only the source moves.
- Rich land is then worth raiding and poor land isn't: the Clans want what the Crown has spent twenty turns building.
- Left for a second step: granaries, roads, and anything else gold can buy.

## Settled in building it [Claude's calls, all numbers in one line of the rule]

- Free land starts at 2 and creeps to 3 by itself, whoever holds it. Capitals start at 5. Only the Crown takes land past 3.
- Your own capital is outside it. A Clans capture of a rival's capital eats it like any land.
- A besieged province neither grows nor is eaten.
- The number is public, like a province's base income: raiders have to be able to see where the food is, and the Crown to see what it stands to lose.
- The computer's Clans count every point they could eat when they choose where to march, and raise no levies on land they have stripped. They do not give
  stripped land up on purpose: it still counts toward the land win.

## Later

- Granaries (prosperity grows faster), roads between provinces, and anything else gold can buy.
