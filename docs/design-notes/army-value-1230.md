# What an army is worth (12-30, the owner)

"We should probably be calculating army value. That would help our balancing efforts and just anything else we need to calculate or tune
based on that." It is `rules/army_value.gd`, one number on one scale: a Spearman is 10.

## Measured, not guessed

`tools/balance/army_worth.gd` fights random battles with the real rules (plain ground, three peoples, two armies in five wounded, seven in ten
led, one in four with its ruler, no spells). `tools/balance/army_worth.py` finds the worth per kind that best says who wins, and judges it
on battles it never saw. 20,000 battles, 5,000 kept back (`army-value-1230-fit.txt` has every number):

| what picks the winner | right |
|---|---|
| attack + defense, the card until today | 68% |
| gold | 77% |
| hit points x (attack + defense), the danger check until today | 79% |
| the computer player's own guess | 82% |
| **the measured value** | **88.5%** |

A coin would be right half the time, and some battles are close enough that nothing could do better.

## What it says about balance

- A **leader multiplies** an army, it doesn't add to it. In a fight the dear ones are not the best: Lord Marshal (50 gold) x1.43, Knight
  Captain (45) x1.63, Warchief (35) x1.77, Fang-Sworn (20) x1.59. What the dear ones do on the march isn't in this number.
- **Worth per gold**: Spearmen 1.25 are the worst buy in the game, Hundred-Wick 1.55 the best. The rest are 1.30 to 1.46.
- A **wounded** fighter at half its hit points is still worth about three quarters.
- **Rulers** differ a lot as leaders: Thornmane Avatar x1.58 and Aurel King x1.54, the Ever-Regent x1.11, Fang Chieftain x1.18. Their other
  powers aren't in it.

None of that changed a rule: they are the owner's to weigh.

## Where it is used

The army card (which now counts wounds and says what it will be when healed), the Armies panel, Army setup, the muster forecast, the hover
on the board, the Threat lens, the check that decides whether a danger needs fighting out (its safe ratio went from 3.0 of the old measure to
1.8 of this one), and how many battle layers the music brings in. **The computer player still judges with its own** (`AIPlayer._value_of`):
it knows terrain, walls and traits this leaves out, and changing it needs its own balance run.

A new unit needs measuring: `test_army_value` fails until it is in the table. Until then its numbers stand in (`by_stats`, right 82%).
