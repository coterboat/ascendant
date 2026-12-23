# Baseline: today's tree: 120 games of three, pace standard, today's tree

- Length: median 27.0 turns; quartiles 19 / 35; over 40 turns: 20; at the cap: 3.
- Problems: 1 violations, 0 errors (first: [{'check': 'occupied_not_captured', 'detail': "ravenhold holds only beasts armies but belongs to 'candlewake'.", 'seed': 72, 'turn': 25}]).

| | wins | tree (list price) | winner: spent / share of tree / nodes | every seat: spent / share / nodes | research gained (winner / seat) | paths taken | battles a game (rivals / Free Holds) |
|---|---|---|---|---|---|---|---|
| Crown | 46 (38.3%) | 285 | 268 / 94% / 12 | 230 / 81% / 11 | 283 / 245 | celestial_host 66, living_iron 54 | 6.6 / 4.9 |
| Clans | 24 (20.0%) | 285 | 230 / 81% / 11 | 212 / 75% / 10 | 250 / 218 | thorn_wild 60, blood_pact 60 | 5.8 / 2.7 |
| Candlewake | 47 (39.2%) | 285 | 285 / 100% / 13 | 230 / 81% / 11 | 290 / 238 | red_wake 65, golden_wake 55 | 6.6 / 5.9 |

## Research a turn (winner, median)

| turn | rate | gained so far |
|---|---|---|
| 1 (117 games) | 6 | 6 |
| 5 (117 games) | 8 | 37 |
| 10 (117 games) | 10 | 87 |
| 15 (111 games) | 11 | 141 |
| 20 (84 games) | 12 | 194 |
| 25 (63 games) | 13 | 255 |
| 30 (44 games) | 14 | 314 |
| 35 (27 games) | 13 | 380 |
| 40 (20 games) | 12 | 438 |

## Crown: every node, how often and when (120 seats)

| node | taken | median place in the order | median turn |
|---|---|---|---|
| crown_drillyard | 100% | 1 | 2 |
| sunlance | 77% | 2 | 4 |
| shield_of_law | 80% | 2 | 4 |
| crown_arbalests | 82% | 3 | 6 |
| crown_charters | 80% | 3 | 5 |
| crown_oath_dawn | 55% | 4 | 8 |
| crown_oath_forge | 45% | 4 | 8 |
| crown_celestial_host | 55% | 5 | 11 |
| crown_living_iron | 44% | 5 | 11 |
| dawn_blessing | 68% | 7 | 14 |
| sunburst | 44% | 7 | 18 |
| sanctum_ward | 74% | 7 | 14 |
| bastion | 34% | 7 | 18 |
| sun_mastery | 52% | 9 | 22 |
| law_mastery | 52% | 9 | 24 |
| crown_stables | 66% | 10 | 20 |

First four picks, the commonest orders (6 distinct):

- 27: crown_drillyard > shield_of_law > crown_arbalests > crown_oath_forge
- 26: crown_drillyard > sunlance > crown_arbalests > crown_oath_dawn
- 22: crown_charters > sunlance > crown_drillyard > crown_stables
- 18: crown_drillyard > sunlance > crown_charters > crown_oath_dawn
- 14: crown_drillyard > shield_of_law > crown_charters > crown_oath_forge

## Clans: every node, how often and when (120 seats)

| node | taken | median place in the order | median turn |
|---|---|---|---|
| beasts_boar_hide | 100% | 1 | 2 |
| briar_snare | 72% | 2 | 3 |
| bloodbolt | 75% | 2 | 3 |
| beasts_raiding | 83% | 3 | 5 |
| beasts_oath_grove | 50% | 4 | 8 |
| beasts_oath_blood | 50% | 4 | 8 |
| beasts_thorn_wild | 49% | 5 | 12 |
| beasts_blood_pact | 48% | 5 | 12 |
| call_the_pack | 64% | 6 | 15 |
| beasts_forest_stride | 62% | 7 | 13 |
| bloodrot | 66% | 7 | 16 |
| blood_moon | 32% | 7 | 21 |
| wake_the_greenwrath | 35% | 7 | 20 |
| beasts_bone_fangs | 71% | 9 | 21 |
| blood_mastery | 42% | 9 | 26 |
| wild_mastery | 42% | 9 | 25 |

First four picks, the commonest orders (6 distinct):

- 23: beasts_boar_hide > briar_snare > beasts_raiding > beasts_oath_grove
- 21: beasts_boar_hide > bloodbolt > beasts_raiding > beasts_oath_blood
- 20: beasts_raiding > bloodbolt > beasts_boar_hide > beasts_forest_stride
- 20: beasts_boar_hide > briar_snare > beasts_bone_fangs > beasts_oath_grove
- 19: beasts_boar_hide > bloodbolt > beasts_bone_fangs > beasts_oath_blood

## Candlewake: every node, how often and when (120 seats)

| node | taken | median place in the order | median turn |
|---|---|---|---|
| wake_thicker_tallow | 100% | 1 | 2 |
| draw_the_warmth | 78% | 2 | 3 |
| wax_skin | 74% | 2 | 4 |
| wake_sitting_up_early | 100% | 3 | 4 |
| wake_oath_snuffed | 54% | 4 | 7 |
| wake_oath_kept | 46% | 4 | 7 |
| wake_red_wake | 54% | 5 | 10 |
| wake_golden_wake | 45% | 5 | 10 |
| kindle | 76% | 6 | 12 |
| raise_the_snuffed | 64% | 6 | 13 |
| bonfire_night | 46% | 7 | 17 |
| candlemass | 41% | 7 | 17 |
| wick_mastery | 64% | 8 | 21 |
| wax_mastery | 48% | 8 | 23 |
| wake_hungry_gleaners | 65% | 9 | 21 |
| wake_brighter_flare | 57% | 10 | 23 |

First four picks, the commonest orders (2 distinct):

- 65: wake_thicker_tallow > draw_the_warmth > wake_sitting_up_early > wake_oath_snuffed
- 55: wake_sitting_up_early > wax_skin > wake_thicker_tallow > wake_oath_kept
