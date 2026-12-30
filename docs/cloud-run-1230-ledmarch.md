# Cloud run 2026-12-30: units march only when led

Branch `led-march-1230`, from 2b2ca42d. Asked for by Alex: "make it to where units can't move without a commander", and "then leaders
should be able to lead troops. Then like faction leaders".

## What it does

One flag, `GameState.led_march`. It means something only with hired commanders on, and is saved only when true, so older saves,
replays and fixtures play as they did. On: every new game made with Hired commanders ticked (no new control), and the three guided
first games. Off: everything else unless it is named (`ASCENDANT_LEDMARCH=1` with `ASCENDANT_OFFICERS=1` for the bench).

- **An army with regular units marches only if it has a commander, or the ruler stands with it and marches to the same place.** Otherwise
  the order is refused, by the order book, the resolver and the forecast alike, with the reason and what to do: "Nobody leads the
  Crown's 5th, so they can't march. Hire a commander here, or bring one to them."
- A ruler alone, a commander alone or with units, and summoned creatures on their own move freely.
- Unled units hold, fight where they stand, sally, and can be recruited, split and merged in their province. Orders inside a province
  come before marches, so an army given a commander this turn marches this turn.
- **The ruler leads troops.** One march order, from the ruler's card or the army's, takes both, and cancelling one takes back both. The
  ruler's card has "Marches with": each army there, or March alone. An army with its own commander can be picked too (the ruler rides
  beside). The army card says "Led by the Ever-Regent · Leads 5/10 units"; odds, marks on the map and forecasts count both.
- Danger warnings, "who could come" lines and the threat lens no longer count rival units that nobody leads. Under fog, an army not seen
  clearly counts as led.
- Codex page "Units march only when led", and the pages on moving, armies, commanders and the ruler's army read differently in such a
  game. A first-time hint says it once in a normal game.

## Choices, and how to undo each

| Choice | Why | To undo |
|---|---|---|
| If a leader falls away from home, the units **hold** there | It costs something to lose a leader, there is always a way out (a commander walks to them, the ruler comes, or one is hired in a fort of yours), and nothing moves without your order | Would need a new rule in `TurnResolver`; nothing here is in its way |
| The ruler leads **one** army without a commander a turn | "One leads each army", as before | The `ruler_leads_another` check in `OfficerRules.march_refusal` |
| An army the ruler leads **can** now be given a commander, who then leads it | Otherwise a hire at home stood idle beside the ruler, who was then tied to the garrison | `OfficerRules.ruler_keeps_out` |
| The ruler stays an army of its own, so a march of ruler and army is two lines in the tray | The save and every rule about rulers stay as they are | - |
| "March alone" lasts one turn and is not saved | It orders nothing by itself | `OrdersController.ruler_pick` |
| Mages count as units that need a leader; siege engines (which are never an army of their own) and summoned creatures don't | Creatures of a ritual would be stranded where they appear | `OfficerRules.needs_leader` |
| Guided games: the Clans' second pack starts with a Fang-Sworn | The guide marches it on turn 1 | `"leader"` in `data/first_game.gd` |
| Guided games: after the split, the guide asks to merge the leaderless half into the other led army; it asks for a leader at the captured fort before more soldiers | Without this the Crown's lesson took 18 turns and the Candlewake's 16 | `data/first_game.gd` ("merge", "lead_front"), `GuideScript` |
| The whole rule | | `out["led_march"] = true` in `ui/new_game_screen.gd` (twice) and `rules/first_game_setup.gd` |

## The computer (`ai/ai_leaders.gd`, nothing of it runs without the rule)

First, units and leaders in one province come together. Units nobody leads are then planned as garrisons, never as attackers. A ruler
whose build sends it to the field leads the biggest leaderless army beside it. A commander with no units, or a small led army next door,
goes to units waiting in the field. It hires before it buys troops when three or more units wait (one a turn, the kind worth its price).
It does not fear rival armies that can't march.

## Measured

Three-way games on Noonfork, Normal, Standard pace, every system, fog and the win by land, seeds 1 to 6, the same with the rule off and on
(`tools/autoplay/led_trace.gd`). Twelve games: enough to see it go passive, too few to judge balance.

| | rule off | rule on |
|---|---|---|
| Battles between peoples a game | 12.8 (11, 14, 3, 14, 5, 30) | 13.2 (23, 14, 2, 9, 25, 6) |
| The same per turn | 0.46 | 0.41 |
| Battles against Free Holds a game | 11.8 | 12.0 |
| Provinces of 18 held by the three at turn 10 | 17.0 | 17.2 |
| Share of units under a leader, whole game | 58% | 88% |
| Commanders hired a game, all three | 13.7 | 21.5 |
| Marches ordered a turn, all three | 15.7 | 9.4 |
| Turns a ruler marched at the head of a leaderless army (all games) | 141 | 62 |
| Average length, turns | 27.8 | 32.0 |
| Games reaching the cap | 0 | 0 |
| Marches refused, errors | 0 | 0 |
| Won by Crown / Clans / Candlewake | 1 / 4 / 1 | 3 / 2 / 1 |

It fights as often per game and takes land as fast, in fewer and larger armies (that is the drop in marches). Per turn it fought about a
tenth less, and games ran about four turns longer. One game (seed 6, off: 30 battles) makes most of that difference, so six pairs can't
say whether it is real.

The guided games, played by `tools/qa/follow_guide.gd` doing only what the guide points at. All were won with every step done:

| | rule off | rule on |
|---|---|---|
| Crown (three seeds) | turn 8, 8, 8 | turn 8, 8, 8 |
| Clans | turn 5 | turn 3, 3 |
| Candlewake | turn 6 | turn 7, 6 |

The Clans' lesson is shorter because the second pack now has a leader. If that is too quick, take one unit from it.

## Not checked

- Balance between the peoples: twelve games can't show it. The Candlewake raises many small hosts and may feel the rule most.
- The Twin Isle beyond the two 14-turn games in the tests, larger maps, and the computer at Easy outside the guided games.
- No person has played it. The cards were looked at in three still pictures at 1600x900, before two small wording changes.
- `rules/first_game_setup.gd` `config()` is also being edited in another session (deep research, oaths): expect a small merge there.

playtest: march your ruler from the capital with two armies beside it, then try each "Marches with" choice; lose a commander far from home and see whether getting the units moving again feels fair or a chore; watch whether the computer still comes at you.
