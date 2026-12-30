# Prosperity: one number the Crown builds and the Clans eat (30 December, an idea, not built)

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

## What the game does today

- Settled Land is already a hidden prosperity: the Crown's provinces go from 2 less to 3 more gold over 16 turns (`rules/livelihood_rules.gd`).
  Losing one sets it back to the start, unless it is retaken within 2 turns.
- The Clans are paid for held land like everyone, and on top of it for captures (Plunder) and won battles (Spoils). Nothing drains.
- **Fighting is not their main living yet.** Measured with `gold_split` over a few games: about a fifth of their gold comes from fighting (plunder,
  spoils and the raid pay of their roads), four fifths from land they hold. To be what Alex describes, that has to turn round.
- Two older sketches point the same way: "raze and move on" (`docs/cloud-run-1223-ai.md`, question 5) and the Raid Road, "you take, move on, and do
  not garrison" (`tech-trees-1222.md`).

## The smallest version worth playing [proposal]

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

## Open

- What free land starts at. (Low, and the Clans have to go after rivals early.)
- Whether the computer's Clans can learn to leave stripped land and hunt the richest. It is the riskiest part: an empty-handed Clans that sits still
  would be worse than today's.
