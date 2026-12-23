# Cloud run 2026-12-22: commanders you can hire (lane COMMANDERS)

Branch `claude/ascendant-commanders-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green).

## HANDOFF (kept current)

- **State:** design written (below), build starting. Nothing pushed but this page.
- **The switch:** `GameState.officers` (flag `"officers"` in `GameState.create`, the "Hired commanders" box on the new game screen, on by
  default there; `ASCENDANT_OFFICERS=1` for the bench). Off, a game is the main line byte for byte.

## For Alex

(filled in as the choices are built; each is a choice, my pick, and how to undo it)

## What the repo already had (found before designing)

**Commanders exist.** Each faction has one type: the **Knight Captain** (Crown, 35 gold, Inspire), the **Warchief** (Clans, 35, Pack
Leader), the **Lamplighter** (Candlewake, 30, Toll). The start army has one. The rules already say:

- an army keeps **at most one**; it is not counted among the army's units;
- it fights from the **back line**, reached only when every unit in front has fallen;
- while it stands its side has **+2 morale** and its trait; with Iron Discipline the line doesn't break while it stands; under fog its
  army sees as far as a scout;
- it is hired for gold at the capital, or at a keep or citadel in a game with forts;
- armies in one province can move a commander across, swap two, or merge (the Muster board, ARM-1);
- **a ruler travels alone, as its own army**: no units and no commander ever join it. So "one leads each army" is already true here: a
  ruler's army is the ruler, every other army has one commander or none;
- an army with no commander exists, moves and fights like any other.

**Why it feels like there are none.** Three gaps, and they are this lane's work:

1. **The recruit panel never lists the commander.** `OrdersController.recruitable_types()` returns the unit roster only. The rules take
   the order, the computer sends it, a person can't. The one each side starts with is the only one a player ever has.
2. **A commander is a type, not a person.** "Knight Captain", no name, one kind a faction. Nothing on the map says who leads an army.
3. **The computer buys one only when its capital is threatened** and nobody there has one. So rivals' armies are mostly unled too.

## The design, one page

**A commander is a named person you hire for gold where you can recruit, who leads one army.** Everything above stays as it is. Added,
behind the switch:

**1. Three kinds a faction, each one Codex line.** A cheap one so a second army need not march unled, the one you know, and a dearer
one whose trait works *between* battles: what a leader does for an army on the march.

| | cheap (about 20 gold) | as today | the dear one (about 45) |
|---|---|---|---|
| **Aurel Crown** | **Banneret**, Shield Wall. A landed knight under his own small banner. | **Knight Captain**, Inspire | **Lord Marshal**, *Baggage Train*: at the end of a turn in which its army didn't fight, each wounded unit in it heals 2 |
| **Thornmane Clans** | **Fang-Sworn**, Berserk. A champion sworn to the blood. | **Warchief**, Pack Leader | **Packmother**, *Lick Wounds*: after a battle her army wins, each wounded unit in it heals 3 |
| **Candlewake** | **Pallbearer**, Pall. It walks behind the host and is hard to hit. | **Lamplighter**, Toll | **Wick-Trimmer**, *Trimmed Wick*: its army's flame never falls below 1, so it never gutters |

The cheap ones carry a trait the game already has; the three new traits are rules of the map, not of the battle, so no battle is
fought differently and the battle report needs no new words. Every commander still gives the +2 morale, the back line and the sight.
So the Crown rests to heal, the Clans win to heal, and the Candlewake keep the flame: each in its own character.

**2. Names.** Every commander gets a name from its faction's list when hired (the start army's too), fixed by the game's seed:
"Ser Aldric Vane, Knight Captain", "Urska Three-Scars, Warchief", "Brother Gutter, Lamplighter". The army's card and its marker say
"led by" with the name. A rival's commander is named when you see its army exactly.

**3. The brake: the price rises.** The first two commanders a realm has cost the list price; every living commander beyond two makes
the next one 10 gold dearer (the third +10, the fourth +20). The price breakdown says so. No hard cap: a wide realm can lead every army
if it pays, and a dead commander makes the next one cheaper again. It is one number to tune.

**4. Plain answers.**
- *Can an army with no leader exist and move?* **Yes**, exactly as today. A commander is an upgrade, never a licence.
- *One leads each army.* A ruler's army is the ruler alone (today's rule); every other army has one commander or none. A commander sent
  to an army that has one is **refused**, and the refusal names the labelled action that does work: **Swap commanders**. When two led
  armies merge, the army being joined keeps its leader and the other **stays behind in the province as an army of its own**; the
  Muster board says so before you confirm.
- *When one dies?* It dies in battle like any fighter, once the line in front of it is gone. The turn report names it. The army goes on
  without a leader, the name is not used again that game, and the next hire is cheaper. No heir, no ransom.
- *Experience?* **None.** No system. The name is what you get attached to.
- *Where do they stand?* In the back line, as today.
- *A ruler stays more.* A ruler costs no gold, fights in its own rank with ruler-sized numbers, gives its own +2 on top, has a province
  ability and comes back or is succeeded. A commander is one fighter with one trait who stays dead.

**5. The computer.** At Normal it hires a commander at its capital when the armies there have four or more units and no leader: the
dear kind when it has gold to spare, the cheap kind otherwise. (Crude on purpose; it already knows what +2 morale is worth.)

**6. The interface.** The recruit panel lists the commanders under the units, with name-to-be, price and its breakdown. The army card
says "Led by Ser Aldric Vane, Knight Captain" or "No commander"; the marker's hover says the same. The Muster board keeps its
labelled actions (move the commander, Swap commanders, Merge all) and says where a displaced leader goes.

**7. What holds.** Hot-seat and fog use the same state. A save carries the names and the new kinds only in a game with the switch on, so
every old save loads and plays by the old rules.

**The bench.** Games of three on seeds 1-120 and the six duels, switch off against on, each faction 25-40% (duels 40-60%).
