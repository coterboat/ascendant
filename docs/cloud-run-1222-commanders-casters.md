# Caster commanders and casting rulers: design, one page (the commanders are built; the new spells are not)

**Built, 12-23, behind the new game screen's "Casters" box (unticked; it needs Hired commanders and Magic), `ASCENDANT_CASTERS=1`
for benches:** one caster commander a people, the **Sunstone Magister**, the **Briar-Seer** and the **Vigil-Keeper** (Alex's name),
40 gold, command 3, +1 morale, second rank. Each casts its people's researched battle spells every round and its rituals, as a mage
does, at **mastery +1** (Alex: "mastery is good"). The army card says "Casts Sunlance · Mastery 1". The Vigil-Keeper leans into the
ruler's Vigil, as he asked: it keeps the Vigil in the field, so its army's flame does not fall on a quiet turn (this stands in for
Bank the Flame below, as a standing trait, not a ritual). The computer hires one once it knows two spells and has gold to spare:
in 12 smoke games on Noonfork, about one game in ten, 0 problems. Tests: `tests/test_caster_commanders.gd`.
**Not built:** the four new spells (Bank the Flame as a ritual, Call the Fallen, Consecrate, Blood Scent), mastery scaling for
Kindle, and any change to which rulers cast. **Not benched** beyond the smoke run, so the box stays unticked.
My two picks he has not ruled on are data: `OfficerData.CASTER_MORALE` (1) and Call the Fallen (not built).

Lane COMMANDERS, 12-22. For Alex's asks: "spellcaster specific commanders, heroes ... as well as faction leaders, be able to cast
spells, and then the better spellcaster they are, the better those spells are" and "each faction with their mechanics having unique
spells". Design first; nothing here is in the code. Facts are from `data/magic.gd`, `rules/magic_rules.gd` and the battle rules.

## What the game already does

- **Who casts today:** mage units (Sunstone Adepts, Thornmane Shamans, Chandler's Apprentices: about 15 gold, second rank, recruitable
  once a spell is researched) and **rulers**: the Ever-Regent (Sun and Law) and Half-Death (Wick) cast in battle and cast rituals; the
  Great Thornmane (Wild), the Fang (Blood) and Mother Tallow (Wax) cast rituals only; King Corvane casts nothing.
  **A commander never casts.**
- **Spells:** two schools a people (Crown Sun and Law, Clans Wild and Blood, Candlewake Wick and Wax). Battle spells are free and cast
  every round from the spellbook's order; rituals cost gold, reach 0 to 2 provinces from the caster's army, one per army a turn.
- **"How good a caster is" already exists: mastery, 0 to 3.** A mage has 0; a ruler has its ability rank minus 1 in its own schools;
  the school's mastery node adds 1 and the people's transformation adds 1. It already makes the same spells better, in one line each:
  Sunlance 4 damage +1 a point, Dawn Blessing heals 12 +4 a point, Call the Pack 3 wolves +1 a point, Sanctum Ward +1 turn a point.
- **So two of his three points are half built.** Rulers cast (some better than others, by who they are), and a visible number scales
  the spells. What is missing is a caster who leads, and spells that work each people's own mechanic.

## Proposal, smallest form

**1. One caster kind a people, hired like the other commanders (a fourth button in the hire row).** About 40 gold, command 3 (the
smallest: it is a poor leader), +1 morale instead of +2, stands in the second rank with the mages, not the back line.

| | name | schools | in a line |
|---|---|---|---|
| Aurel Crown | **Sunstone Magister** | Sun, Law | An adept of the sunstone who has taken a field command. |
| Thornmane Clans | **Briar-Seer** | Wild, Blood | She reads the thorn and the blood, and the warband follows where she points. |
| Candlewake | **Vigil-Keeper** (was Taper-Reader) | Wick, Wax | One who keeps the Vigil in the field: the watch over the flame that the ruler keeps at the Long Vigil. |

**2. The number is mastery, shown everywhere as "Mastery 0-3".** A mage casts at 0, a caster commander at **1**, rulers as today.
The mastery node and the transformation still add 1 each, to everyone, capped at 3. No experience: a caster gets better only by what
the realm researches. The army card says "Casts Sunlance · Mastery 2"; the forecast already counts casters and would count this one.

**3. A caster leader and mages in one army: side by side.** Each casts at its own mastery; the leader casts first. I would *not* lift
the army's mages to the leader's mastery: that is the doom-stack he is worried about (six adepts at mastery 3).

**4. Rulers.** Unchanged in who casts what; the ruler panel and army card gain the same "Casts … · Mastery N" line. If he wants King
Corvane or the battle-shy three to cast in battle, that is one row each in `MagicData`, and a balance question, not a build.

**5. Each people's casters work its own mechanic.** Existing spells that already do, scaled by mastery first; then at most two new
ones a people, each one line.

| | already touches its mechanic | make it scale | new, one line each |
|---|---|---|---|
| **Candlewake** (flame, wax, the dead) | Kindle (+1 flame), Bonfire Night, Raise the Snuffed (+1 a point) | Kindle: at mastery 2 it also holds the flame a turn | **Bank the Flame** (Wick ritual): one army's flame does not fall for 1 turn +1 a point. **Call the Fallen** (Wax ritual, only in a game with the Procession): the dead lying in the caster's province rise this turn, 1 more a point. |
| **Aurel Crown** (holy ground, forts, law) | Dawn Blessing (+4 heal a point), Sanctum Ward (+1 turn a point), Bastion | nothing needed | **Consecrate** (Sun ritual): a province you own is Hallowed Land (heals 3 a turn) for 2 turns +1 a point, whatever your path. |
| **Thornmane Clans** (the forest, the pack, blood as coin) | Briar Snare (8 in forest, +1 a point), Call the Pack (+1 a point), Bloodrot (+4 a point), Greenwrath | nothing needed | **Blood Scent** (Blood battle spell): the first enemy to fall gives every unit of yours +1 attack that battle, +1 more at mastery 2. |

**6. The computer** hires its caster kind once it knows two spells and has an army of four without a leader, and casts as its mages do.

**7. The spell I fear most at high mastery:** Dawn Blessing. At mastery 3 it heals 24 a turn to every army in a province; a Magister
makes mastery 2 cheap. Second: bolts. Three casters at mastery 3 put 21 sure damage a round into one target. If a band breaks, the
first knob is "a caster commander's own mastery counts for battle spells only".

## What I need decided

1. Is **mastery** the word (the game already says "+1 per point of Sun mastery"), or does he want another?
2. The three names.
3. Does a caster commander give morale at all (I say +1)?
4. Call the Fallen depends on the harvest lane's Procession being accepted. Without it the Candlewake get Bank the Flame only.

## For the tech-tree lane

Mastery is the hook. Today it comes from two research steps (a school's mastery node, the transformation). If spells come from steps
on an identity road, nothing here clashes: **research unlocks spells and raises mastery (to the cap of 3); hiring decides who casts
them and where.** I would not add caster slots or levels or mana: one leader an army is already the cap on caster commanders, and gold
is the cost of rituals. The new spells above are each a step on their school's road (Bank the Flame: Wick II; Call the Fallen: Wax
II; Consecrate: Sun II; Blood Scent: Blood I), if the tree wants them.
