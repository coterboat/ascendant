# Cloud run 2026-12-22: commanders you can hire (lane COMMANDERS)

Branch `claude/ascendant-commanders-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green).

## HANDOFF (kept current)

- **State:** built, tested, pushed. `claude/ascendant-playnotes-1222` (ddd9a05) is merged in; `claude/ascendant-harvest-1222` had not moved
  past a52f85e when last fetched; `claude/ascendant-factionui-1222` is not merged here (it merges clean: tried, then left for the director).
- **The switch:** `GameState.officers`. It is the flag `"officers"` in `GameState.create`, the **Hired commanders** box on the new game
  screen (ticked: `NewGameScreen.OFFICERS_DEFAULT`), `"officers": true` in a game's config and its saves, and `ASCENDANT_OFFICERS=1` for
  the bench. Off, a game is the main line byte for byte (`tests/test_officers.gd`, first test).
- **Where it lives:** `data/officers.gd` (kinds, names, numbers), `rules/officer_rules.gd` (everything the rules do), then one-line hooks
  marked `12-22` in `turn_resolver.gd` (hire, name, one a turn, the fallen, the healing step), `ruler_rules.gd` (the price part),
  `wick_rules.gd` (Trimmed Wick), `faction.gd`/`unit.gd`/`game_state.gd` (save), `fog_rules.gd`, `ai_player.gd` (`_plan_recruits`).
  Screens: `RecruitSection._add_commander_rows`, `ArmyCard._add_leader`, `MusterBoard` (Give commander), the new game box, three Codex
  pages. Tests: `tests/test_officers.gd` (11), `tests/test_officers_ui.gd` (8).
- **How to see it:** New game (the box is ticked) → click your capital → Recruit: the row "Hire a commander" is above the units. Hire one,
  end the turn, click the new army: "Led by …" under its name, and under Armies here the buttons Give commander / Swap commanders / Merge all.
- **Tools:** `tools/autoplay/commander_trace.gd` (what the computer hires; `--report` makes the table), `tools/shots/commander_shots.gd`.
- **Not done:** see "What is still wrong" under the pictures, and the last section.

## For Alex

Each is a choice I made, my pick, and how to undo it.

1. **Commanders were already in the game; you just could not hire one.** The rules had the Knight Captain, Warchief and Lamplighter all
   along, but the recruit list never showed them. That alone may be most of what you asked for. **My pick:** keep the list's new row even
   if you throw the rest away. *Undo:* untick Hired commanders.
2. **Three kinds a people, not one.** A cheap one, the one you know, a dear one with a trait of the march (the table below). **My pick:** yes,
   but the cheap kinds are the weak part: their trait (Shield Wall, Berserk, Pall) only matters once the line has fallen. *Undo one kind:*
   delete its row in `OfficerData.KINDS`.
3. **The brake is a rising price, not a cap.** Two at list price, then +10 gold for each living commander you already have, and one hire a
   turn. **My pick:** this, because a cap is a wall and a price is a decision. *Change:* `OfficerData.FREE`, `STEP`, `HIRES_A_TURN`.
4. **One leads each army, and a ruler's army is still the ruler alone.** I did not change that a ruler travels alone. If the playnotes
   lane lets units join the ruler, a commander must still be refused there. **My pick:** leave it. Nothing to undo.
5. **Merging two led armies: the one being joined keeps its leader, the other stays in the province as an army of its own.** That was
   already the rule; the Muster board now says it by name before you order it. **My pick:** keep; the alternative (send him home to a
   fort) moves a man across the map for free. *Undo:* nothing was changed in the rule.
6. **A commander that dies stays dead; no experience.** The turn report and the Chronicle name him. **My pick:** keep it this small.
7. **Names.** Twenty a people, picked by the game's seed: "Ser Aldric Vane", "Urska Three-Scars", "Brother Gutter". They are mine, not from
   `design/`; please strike any that sound wrong. *Change:* `OfficerData.NAMES`.
8. **Under fog a rival's commander is shown by kind, not by name.** The fog rebuilds rival armies from what you can see, and I did not
   thread names through it. **My pick:** fine for now.
9. **The computer hires by a crude rule.** It buys a plain kind when its morale is worth the gold to the garrison, and the dear kind only
   when rich. It almost never buys the march traits, so the bench says little about them. *Off:* `AIPlayer.hire_commanders = false`.
10. **No new portraits.** The new kinds wear their people's commander portrait; the hire row shows names only. No Ludo credits spent.

## Pictures (`docs/cloud-run-1222-commanders-shots/`)

Staged on the real screens by `tools/shots/commander_shots.gd` (Noonfork, the Crown, 120 gold given for the picture), each looked at.

| picture | shows | what is still wrong |
|---|---|---|
| `1_recruit_kingdom.jpg` | the recruit list at Crownkeep: "Hire a commander to lead an army (one a turn)", then Banneret 20, Knight Captain 35, Lord Marshal 45, above the units | the three buttons have no faces and say nothing of what each does until you hover; the row pushes the Siege Ram below the fold |
| `2_army_card_kingdom.jpg` | the army's card: "Led by Ser Rohese Dunmore, Knight Captain" in gilt under its members | the members line above still ends "…and Knight Captain", so the leader is said twice |
| `3_hire_queued_kingdom.jpg` | a Lord Marshal ordered: the row greys (one a turn), the tray says "Lord Marshal", the card says it forms a new army | the capital's army already had a leader, so he arrives **alone** as his own army and you must give him units yourself; the board's badge says "+1 unit" for a commander |
| `4_muster_merge_kingdom.jpg` | the Marshal's army, Armies here: Merge all, Swap commanders, the new Give commander (greyed: the other army has a leader), and the merge's forecast ending "One leads each army: Ser Rohese Dunmore leads on, and Marshal Sabine Aldous stays behind here as an army of its own." | the forecast is a wall of words before that line; the greyed Give button's reason is only in its hover |

Not pictured: the Clans' and Candlewake's rows (same code, their names), the board marker's hover ("…, led by Ser Rohese Dunmore, Knight
Captain"), the playnotes lane's Armies panel (its leader column now gives the name), the new game screen's box (end of the seed's row).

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
"led by" with the name. (As built: a rival's commander under fog is shown by kind only.)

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

**5. The computer.** At Normal, when the garrison at its capital has no leader, it weighs the plain kinds like any recruit (what +2
morale adds to the garrison's odds, for the gold), and hires the dear kind outright when it has four units to lead and 40 gold to spare
after. (As built; cruder than first written.)

**6. The interface.** The recruit panel lists the commanders in one row above the units, with name-to-be, price and its breakdown. The army card
says "Led by Ser Aldric Vane, Knight Captain" or "No commander"; the marker's hover says the same. The Muster board keeps its
labelled actions (move the commander, Swap commanders, Merge all) and says where a displaced leader goes.

**7. What holds.** Hot-seat and fog use the same state. A save carries the names and the new kinds only in a game with the switch on, so
every old save loads and plays by the old rules.

**The bench.** Games of three on seeds 1-120 and the six duels, switch off against on, each faction 25-40% (duels 40-60%).
