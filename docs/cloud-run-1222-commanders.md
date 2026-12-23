# Cloud run 2026-12-22: commanders you can hire (lane COMMANDERS)

Branch `claude/ascendant-commanders-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green).

## HANDOFF (final, 12-23)

Branch `claude/ascendant-commanders-1222`. Merged in: playnotes 4086bf9, harvest 339e24e. The play branch has this lane up to f512594
(prices, command size, ruler-led, casters behind their box); what came after (the computer's stack split, band gathering, leader to
host, the caster's face) is on this branch only, by the director's decision, as "ready to try".

**The one switch.** `GameState.officers`: the "Hired commanders" box on the new game screen (ticked), `ASCENDANT_OFFICERS=1` for
benches. Off, a game is the main line byte for byte. Casters have their own box, "Casters", unticked (`GameState.casters`,
`ASCENDANT_CASTERS=1`; needs hired commanders and magic).

**Prices as landed** (in a game with the switch; the shipped prices are untouched):

| | cheap | usual | dear | caster (own box) |
|---|---|---|---|---|
| Aurel Crown | Banneret 20 | Knight Captain **45** (35 shipped) | Lord Marshal 50 | Sunstone Magister 40 |
| Thornmane Clans | Fang-Sworn 20 | Warchief 35 | Packmother 45 | Briar-Seer 40 |
| Candlewake | Pallbearer 18 | Lamplighter 30 | Wick-Trimmer 40 | Vigil-Keeper 40 |

The first two living commanders cost list price, each beyond adds 10 gold to the next; one hire a turn. Command: cheap 4 units,
usual 6, dear 8, caster 3, a ruler 10, no leader 4; every 2 units over costs the side 1 morale, at most 4.

**What the computer does now** (each has its own switch; all Normal and up):
- hires a plain commander when its capital's garrison is unled or over its command, weighed like any recruit; the dear kind or a
  caster only when rich (`AIPlayer.hire_commanders`);
- **split:** an army more than 2 over its leader's command hands units to a commander of its own waiting unled in the province, and
  the two march to the same place (`ASCENDANT_SPLIT=0` off);
- **gather** (a people that keeps a flame): never sends a leaderless army alone at a rival's army; an idle leaderless band of 6 or
  fewer merges into, or steps toward, a led host (`ASCENDANT_SWEEP=0` off);
- **leader to host** (same people, same switch): a commander in a small army, or one with no units, crosses to their biggest unled
  army;
- *off:* hiring whenever most armies are unled (`ASCENDANT_WICKHIRE=1` to try): measured, it tripled the spend and won nothing.
- Its ruler is never tied to a marching army.

**Other bench switches:** `ASCENDANT_COMMAND=0` (no command rule), `ASCENDANT_COSTS="warchief=35,fang_sworn=20"` (trial prices),
`ASCENDANT_INSPIRE=1`.

**The best argument for the rule itself** (`tools/autoplay/leader_trace.gd`, 24 Crown v Candlewake duels): fighting with a leader
present the Candlewake's computer won 38 of 79 battles against the Crown; with none, **0 of 28**. The Crown: 63 of 92 led, 6 of 15
unled. And Alex's doom-stack test: 18 units under one Captain win 2% with the command rule, 20% without; the same 18 as three led
armies win 97%.

**Balance as measured, with the map every time:** Twin Isle duels on this lane's bench, 60 a pair: Crown v Clans 51% for the Crown
(the integration lane's check.py row: 45%), Crown v Candlewake 52% (its row: 65%; and my clean arm on its recorder: 57% with
commanders off, 66% on, 30 against 31 on seeds decided in both), Clans v Candlewake 60% for the Clans (its row: 63%). Noonfork
threes, 30 games: 36.7 / 30.0 / 33.3. So commanders are not what costs the Candlewake their duels; that question is with the
pace lane (120 a pair, seat split reported).

**Tests:** `tests/test_officers.gd`, `tests/test_officers_ui.gd`, `tests/test_caster_commanders.gd`. Last full suite: f512594,
every file passing but the playnotes lane's `test_tooltip_diet` (fixed on that lane's later head, not merged here). After it,
only the files each change touches were rerun; they pass.

**Unbuilt:**
- the four new caster spells (Bank the Flame as a ritual, Call the Fallen, Consecrate, Blood Scent), waiting for Alex to see casters;
- a caster bench, so the Casters box stays unticked;
- the computer hiring a leader *for* a stack in the field (it hires only at its capital);
- the Clans v Candlewake duel off against on;
- a rival's commander's name under fog (shown by kind); the cheap kinds' traits still do little from the back line;
- Godot 4.7: built and tested on 4.5.1 only.

**Where things live:** `data/officers.gd`, `rules/officer_rules.gd`, hooks marked `12-22`/`12-23` in `turn_resolver.gd`,
`auto_battle_resolver.gd` (morale: command, a caster's +1), `magic_rules.gd` (caster kind "commander"), `wick_rules.gd`,
`ai/ai_player.gd` (`_plan_recruits`, `_split_to_command`, `_sweep_bands`), screens in `RecruitSection._add_commander_rows`,
`ArmyCard._add_leader`, `MusterBoard`, the new game screen's two boxes, Codex pages `hired_commanders`, `caster_commanders`.
Tools: `tools/autoplay/commander_trace.gd`, `leader_trace.gd`, `tools/balance/command_duel.gd`, `tools/shots/commander_shots.gd`,
`caster_shots.gd`.

## For Alex

Each is a choice I made, my pick, and how to undo it.

1. **Commanders were already in the game; you just could not hire one.** The rules had the Knight Captain, Warchief and Lamplighter all
   along, but the recruit list never showed them. That alone may be most of what you asked for. **My pick:** keep the list's new row even
   if you throw the rest away. *Undo:* untick Hired commanders.
2. **Three kinds a people, not one.** A cheap one, the one you know, a dear one with a trait of the march (the table below). **My pick:** yes,
   but the cheap kinds are the weak part: their trait (Shield Wall, Berserk, Pall) only matters once the line has fallen. *Undo one kind:*
   delete its row in `OfficerData.KINDS`.
3. **The balance is not right yet.** With commanders on, the Clans win 22.5% of computer games of three (25.8% off; the floor is 25%),
   after one pass on prices. **My pick:** play with it on tonight, but do not call it balanced; the next thing to try is in "The bench".
   *Undo:* untick the box.
3b. **The brake is a rising price, not a cap.** Two at list price, then +10 gold for each living commander you already have, and one hire a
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
| `1_recruit_kingdom.jpg` | the recruit list at Crownkeep: "Hire a commander to lead an army (one a turn)", then Banneret 20, Knight Captain 35, Lord Marshal 45, above the units (taken before the tuning pass: the game now says 45 and 50) | the three buttons have no faces and say nothing of what each does until you hover; the row pushes the Siege Ram below the fold |
| `2_army_card_kingdom.jpg` | the army's card: "Led by Ser Rohese Dunmore, Knight Captain" in gilt under its members | the members line above still ends "…and Knight Captain", so the leader is said twice |
| `3_hire_queued_kingdom.jpg` | a Lord Marshal ordered: the row greys (one a turn), the tray says "Lord Marshal", the card says it forms a new army | the capital's army already had a leader, so he arrives **alone** as his own army and you must give him units yourself; the board's badge says "+1 unit" for a commander |
| `4_muster_merge_kingdom.jpg` | the Marshal's army, Armies here: Merge all, Swap commanders, the new Give commander (greyed: the other army has a leader), and the merge's forecast ending "One leads each army: Ser Rohese Dunmore leads on, and Marshal Sabine Aldous stays behind here as an army of its own." | the forecast is a wall of words before that line; the greyed Give button's reason is only in its hover |

| `5_caster_hire_row.jpg` | with Casters ticked: four kinds to hire, the Sunstone Magister (40 gold) among them | four buttons are tight and the names take two lines; the Magister wears the adept's face, the other three still share the Captain's |
| `6_caster_army_card.jpg` | an army under a Magister: "Led by Magister Sabine Aldous, Sunstone Magister · Leads 3/3" and "Casts Sunlance · Mastery 1"; the card gains "Cast a ritual…" | the leader line wraps to two lines |
| `7_caster_battle_bolt.jpg` | the battle viewer, round 1: "First spell: the Sunstone Magister cast Sunlance on the War Bear for 5 sure damage" (4, +1 for mastery) | the Magister is a small robed figure; see the close-up |
| `8_caster_leader_mark_closeup.jpg` | the same frame, close: the Magister (lilac robe) carries what every commander does, the small gold flag and the green morale triangle on its bar, and the side's standard stands beside it | the marks are small; from the default camera it does not read as the leader at a glance |

(5 to 7 are from `tools/shots/caster_shots.gd`.) Not pictured: the Clans' and Candlewake's rows (same code, their names), the board marker's hover ("…, led by Ser Rohese Dunmore, Knight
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
| **Aurel Crown** | **Banneret** (20), Shield Wall. A landed knight under his own small banner. | **Knight Captain** (45 after tuning), Inspire | **Lord Marshal** (50), *Baggage Train*: at the end of a turn in which its army didn't fight, each wounded unit in it heals 2 |
| **Thornmane Clans** | **Fang-Sworn** (15), Berserk. A champion sworn to the blood. | **Warchief** (30 after tuning), Pack Leader | **Packmother** (40), *Lick Wounds*: after a battle her army wins, each wounded unit in it heals 3 |
| **Candlewake** | **Pallbearer** (18), Pall. It walks behind the host and is hard to hit. | **Lamplighter** (30), Toll | **Wick-Trimmer** (40), *Trimmed Wick*: its army's flame never falls below 1, so it never gutters |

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

## The bench

Computer at Normal in every seat, every system on, win by land on (`ASCENDANT_LAND=1`), capital guard as shipped. Games of three: Noonfork,
seeds 1-120. Duels: 60 games a pair, seeds 1-30 in both seat orders. Luck moves a rate about 4 points at 120 games and 6 at 60.
Rows are in `docs/bench-1222/commanders/`. "Off" is the game as it ships: its games of three and Candlewake duels are the harvest lane's
recorded rows (`docs/bench-1222/harvest/today`; I replayed seeds 1-10 on this build with the switch off and all ten came out identical),
its Crown-Clans duels were played here.

| | games of three: Crown / Clans / Candlewake (band 25-40%) | median length | Crown v Clans (40-60%) | Crown v Candlewake | Clans v Candlewake |
|---|---|---|---|---|---|
| **off** (as it ships) | 35.8 / 25.8 / 37.5 | 25 | Crown 53% | Crown 42% | Clans 37% (miss) |
| **on, first prices** (Captain and Warchief 35) | 35.8 / **20.8** / **41.7** | 25.5 | Crown **62%** (miss) | Crown **63%** (miss) | Clans 33% (miss) |
| **on, tuned once** (what is on the branch) | **42.5** / **22.5** / 35.0 | 24.5 | Crown 57% | Crown 54% | Clans 32% (miss) |

**The band breaks, and one tuning pass did not mend it.** Said plainly:

- **First prices:** with every kind at its design price the Crown won its duels 62-63% and the Clans fell to 21% of games of three. The
  Knight Captain is the reason I could find: Inspire gives +2 morale on top of every commander's +2, so one 35-gold hire is worth +4
  morale to an army, and the Crown's computer bought 4.5 of them a game.
- **The one tuning pass** (in games with the switch only; the shipped prices are untouched): Knight Captain 35 → 45, Lord Marshal 45 → 50,
  Warchief 35 → 30, Fang-Sworn 20 → 15, Packmother 45 → 40.
- **What it bought:** all three duels moved toward the middle. Crown v Clans and Crown v Candlewake are in band, and Crown v Candlewake is
  better than the game as it ships (54% against 42%).
- **What it cost, and what is still broken:** in games of three the **Clans are at 22.5% (27 wins of 120), under the 25% floor**, and the
  Crown at 42.5% is over a 40% ceiling (inside the bench tool's own 25-42% by half a point). The Clans were one win over the floor before
  commanders (25.8%), so this is the old Clans weakness made a little worse, not a new one: they fall out first in 26 of 120 games. Clans v
  Candlewake misses with or without commanders.
- **I stopped at one pass, as briefed.** What I would try next, in order: the land-win lane's Heavy Tithes for the Clans' two weak builds
  (`RulerRules.tithed_clans`, built and off, measured there at +8 points for the Clans in games of three); then the Warchief at 25; then
  the Knight Captain's Inspire at +1 in games with hired commanders.
- **Snowballing:** median length is the same (24.5 against 25 turns) and 117 of 120 games still end by land, so the rising price does
  not visibly speed up or slow down a leader. That is all this bench can say about it.
- **Simulator checks:** 0 invariant violations and 0 errors in the tuned run's 300 games. (The first run flagged 6 "hp_ledger" lines: the
  simulator's own bookkeeping did not know the march traits' healing. Fixed in `tools/autoplay/magic_log.gd`; the rules were right.)

**What the computer does with them** (`tools/autoplay/commander_trace.gd`, 20 games of three, seeds 1-20, tuned prices, 0 problems):

| | hired a game, by kind | gold on them a game | fell a game | healed by march traits | its armies that had a leader |
|---|---|---|---|---|---|
| Aurel Crown | Knight Captain 3.0, Lord Marshal 0.2, Banneret 0.1 | 176 | 1.6 | 0 hp | 22% |
| Thornmane Clans | Warchief 2.9, Fang-Sworn 0.6 | 136 | 1.5 | 0 hp | 47% |
| Candlewake | Pallbearer 1.4, Lamplighter 1.1, Wick-Trimmer 0.2 | 92 | 1.1 | 0 hp | 19% |

So the computer hires three or four a game and loses about half of them, but most of its armies still march unled, and it has not once
healed with a march trait.

## Second stage (from Alex's later notes the same night)

**Rulers: "They should be able to do both."** Built as a rule read from the board, with nothing stored and no new order: **your ruler
leads the first army without a commander that it stands with** (`OfficerRules.ruler_led`, `leading_ruler`). March that army and the
ruler's own march is queued with it; march the ruler alone and they part. An army the ruler leads takes no commander: a transfer is
refused ("ruler_leads", naming what to do), a merge leaves the incoming commander behind as his own army, and a hire goes to the next
unled army. A ruler commands 10. What did *not* change: the ruler is still its own piece under the hood, still fights in its own
rank, still dies and is succeeded exactly as before, and it already fought beside every army in its province with its +2 morale. So
"leading" is marching as one, the command of 10, and the one-leader rule; I did not move units inside the ruler's army, which would
have rewritten succession, fog, the Wick and every forecast. *Undo:* it is part of the switch. The computer does not tie its ruler to a
marching army: its ruler stands where it stood, which already gives everything leading gives.

**Command: "add army size somehow under commander."** `OfficerData.COMMAND`: a cheap commander commands 4 units, the usual kind 6,
the dear kind 8, a ruler 10; leaders fighting on one side add theirs together; a side with no leader commands 4. **Every 2 units
beyond that cost the side 1 morale in battle, at most 4.** Units still join and fight (no hard block), they just fight with less
heart; at 8 over, a Knight Captain's whole gift is gone. The army card and the Armies panel say "Leads 4/6", and in red "Leads 14/6:
8 over, -4 morale in battle". The start armies are inside it. Why a penalty and not "units over the limit get no bonus": morale is
one number a side, so there is no "their" bonus to withhold. I first set it at 1 for every 4 (at most 3) and the test below showed it
changed nothing, so it is twice as steep.

Alex's test, `tools/balance/command_duel.gd`: the same Crown units against Clans warbands, 200 battles a cell.

| the Crown's units | with the command rule | without it |
|---|---|---|
| 12, one stack under one Knight Captain | 86% | 86% |
| 12, two armies of six, a Captain each | 100% | 100% |
| 12, one stack, no leader | 0% | 1% |
| 18, one stack under one Knight Captain | **2%** | 20% |
| 18, three armies of six, a Captain each | 97% | 97% |
| 18, one stack, no leader | 0% | 0% |

So at 12 the rule does not yet decide a battle; at 18 a single-leader stack collapses. Two things to know: most of the gap between
one stack and led armies is the extra Captains themselves (each is a strong fighter with +2 morale, 45 gold), not the rule; and an
army with no leader at all loses nearly every time even without the rule, because +4 morale is that large in this game.

**"Merging armies should be instantaneous."** In the rules it already is: musters resolve first, before any march, and the orders
screen plans on the board after them, so a split's new army can march the same turn and a merged army marches with the army it
joined. What reads as a wasted turn is the wording ("· no march", "merges when the turn ends") and that it is shown as an order. I
changed no rule here; I sent the playnotes lane the functions to build drag-and-drop on (`OrdersController.queue_muster`,
`view_state`, `MusterForecast.refusal/of`) and the new refusal code.

**Casters:** the three caster commanders are built behind their own box, unticked (`docs/cloud-run-1222-commanders-casters.md`,
its first paragraph says what is and is not built). The four new spells are not.

**The Clans' commander prices, retuned (12-23).** With resting and the harvest lane's Pack Feeds in the build, the cheap Clans
commanders of my first pass (Warchief 30, Fang-Sworn 15, Packmother 40) won the Clans 63-67% of their duels; the integration lane's
row on the play branch said the same (64%), with or without the Pack. They are back at their design prices: **Warchief 35,
Fang-Sworn 20, Packmother 45** (the Knight Captain stays 45, the Lord Marshal 50). Rows in
`docs/bench-1222/commanders/stage3-clans-prices/`, on this head with harvest 339e24e merged:

| | Crown v Clans | Crown v Candlewake | Clans v Candlewake | Noonfork threes, 30 games: Crown / Clans / Candlewake |
|---|---|---|---|---|
| Twin Isle duels, 60 a pair (about 12 points either way) | Crown 51% | Crown 52% | Clans 60% | 36.7 / 30.0 / 33.3 (about 17 either way) |

Two duels are inside 40-60 and the third sits on the edge (35 of 58 decisive games). I did not take the further step of a dearer
Warchief: it would chase one point of a number that is 12 wide, and the Clans have no room to give in games of three. 0 problems.

**Unit count wording:** the army card's "Leads 6/6" sat beside "Fighters: 7" and read like a miscount, so it now says "Leads 6/6
units" (fighters count the leader; command counts units).

**The computer and command size (12-23).** The trace showed the rule did not shape the computer: largest armies of 31 to 53 units,
one Candlewake host of 160, under leaders who command 6 to 10. The 160 is not raised dead: it is 152 bought Combwardens, 62 of
them recruited into one army at the capital 8 a turn, then gathered with 18 other bands on turn 28 by the Candlewake computer's own
"gather the host" rule (`ai/ai_wick.gd`), which predates command size. Taught, crudely (`AIPlayer._split_to_command`, off with
`ASCENDANT_SPLIT=0`): where one of its armies stands more than 2 over its leader's command and a commander of its own waits unled
in the same province, that commander takes as many units as it commands and marches with the stack to the same place; never beside
an enemy army. 30 games of three on **Noonfork only** each way (Highnoon is on the play branch, not this one, so it was not run):

| Noonfork, 30 games | wins Crown / Clans / Candlewake | army-turns over their leader's command | largest army, median / most |
|---|---|---|---|
| before | 10 / 11 / 9 | Crown 23%, Clans 34%, Candlewake 20% | Crown 16 / 65, Clans 27 / 66, Candlewake 17 / 162 |
| with splitting | 11 / 10 / 9 | Crown 20%, Clans 30%, Candlewake 17% | Crown 15 / 33, Clans 27 / 66, Candlewake 16 / 79 |

A real but small move: the worst stacks are halved, the typical army is the same, nobody's win count moved, 0 problems. It splits
only when a commander happens to be waiting; it does not yet hire one *for* a stack in the field, and the Candlewake's host-gathering
still ignores command. Those are the next two steps if this is the direction.

**The Candlewake's computer gathers its bands (12-23).** The harvest lane's replay found the Candlewake's trouble is the opposite
of doom stacks: at turn 20 they stand as 17.5 armies in 5.7 places, and 257 of 483 battles against rivals had no leader present
(22 won). So I did not cap their host-gathering. Built instead (`AIPlayer._sweep_bands`, off with `ASCENDANT_SWEEP=0`; only a people
that keeps a flame, in a game with hired commanders): a march by a leaderless army into a province where a rival's army stands is
dropped unless a led army of theirs stands or marches there too; and a leaderless army of at most 6 units, idle, with no enemy
adjacent and outside their capital and forts, merges into a led host in its province (only when that does not cool the host) or
steps through their own land toward the nearest one. Measured with the shared `tools/balance/check.py` on the play branch
(fa4fdcb) with this branch merged in, CHECK size, commanders on:

| | Noonfork, 30 games: Crown / Clans / Candlewake | Highnoon | pooled | rival battles a game | quiet last-third turns |
|---|---|---|---|---|---|
| before (`ASCENDANT_SWEEP=0`) | 30 / 43 / 23 | 80 / 20 / 0 (the tool stopped at 10 games) | 42 / 38 / **18** of 40 | 7 | 51% |
| gathering | 43 / 37 / 20 | 40 / 27 / 30 (30 games) | 42 / 32 / **25** of 60 | 7 | 51% |

The Candlewake move from 18% to 25% pooled, and on Highnoon from 0 of 10 to 9 of 30; rival battles and quiet turns are the same, so
it is not more passive by those two measures; 0 problems. At these sizes (30 games is about 17 points either way) that is a hint,
not a finding, and on Noonfork alone they did not move. Not measured: their armies and places at turn 20, and battles fought with
no leader; those need the harvest lane's recorder.

**Do hired commanders sink the Candlewake in duels? No (12-23).** The worry was that with commanders on the Candlewake lose both
duels at about 64% where without them they won. I chased it three ways and then measured the premise.

- *Facts* (`tools/autoplay/leader_trace.gd`, 24 Crown v Candlewake duels): the Candlewake hire 2.8 commanders a game (7% of their
  recruit gold), fight 74% of their battles against the Crown with a leader present, win 38 of 79 of those and 0 of 28 without one;
  at turn 20 they are 11.1 armies, 2.1 with a commander, in 4.6 places. The Crown hires 4.2 (13%), fights 86% led, wins 63 of 92.
- *Tried, on the same seeds:* gathering the bands (60 duels: Crown 66%, against 65% before); a commander crossing from a small army
  to their biggest unled host (66%, the very same games won); hiring whenever most armies are unled (hires 2.8 to 6.6 a game,
  commanders at turn 20 from 2.1 to 4.2, result 11 v 12 against 10 v 13); the Knight Captain's Inspire at +1 on top (9 v 13).
  None moved it.
- *The premise:* on the play branch with this branch merged, the same recorder and the same 60 seeds, **commanders off: the Crown
  wins 32 of 56 decisive duels (57%); commanders on: 33 of 50 (66%).** On the 46 seeds that were decisive in both arms it is 30
  against 31. The "20 points" came from setting check.py's 60 seeds against a 30-game row from another lane's tree. Commanders are
  worth about one game in 46 here; the Crown is ahead of the Candlewake in duels on this build with or without them, and the seat
  decides a great deal (Crown seated first 24-6, Candlewake first 15-15 in the integration lane's row).
- *What is on:* band gathering and leader-to-host stay on (they are how one would play, and gathering had a hint of help in games of
  three). The extra hiring is **off** (`AIPlayer.wick_hires`): it tripled their spending on leaders for nothing.

**Does a merge show at once? (the director's check, `tests/test_officers_ui.gd`, last test.)** Yes, in the state the screens draw
from: the moment a merge is ordered, `MapScreen.board_state()` has one army with the summed fighters, the Armies panel's rows have
one row for it with "Leads 8/6: 2 over, -1 morale in battle", the army joined takes a march that same turn and arrives with
everyone, and cancelling the merge order stands the two apart again. I checked this through the rows and the board state, not by
looking at pixels; the playnotes lane owns the plates. **What still waits a turn:** armies muster only where both *start* the turn.
An army that marches in this turn cannot be merged with until next turn, because musters resolve before marches.

**Also fixed from the first list:** the hire row has faces (the same borrowed portrait for all three kinds of a people) and a line
under it saying where a hire goes ("A hire will lead the Crown's 4th." or "Every army here has a leader: a hire waits here as an
army of his own."); the pictures are retaken at the tuned prices; the Muster Grounds Codex line quotes this game's prices.

**The second bench, Noonfork only** (computer at Normal, every system, win by land, 120 games of three on seeds 1-120, duels 60 a
pair; rows in `docs/bench-1222/commanders/stage2-*`). This build has the harvest lane's resting and mending on, which moved the
baseline, so "off" was replayed. One map: the pace lane's Highnoon numbers are nothing like Noonfork's, so treat these as provisional.

| Noonfork | threes: Crown / Clans / Candlewake (25-40%) | battles between players a game | Crown v Clans (40-60%) | Crown v Candlewake | Clans v Candlewake |
|---|---|---|---|---|---|
| **off** (no hired commanders) | 40.8 / **16.7** / 42.5 | 8.4 | Crown 52% | Crown 49% | Clans 48% |
| **on**, with the command rule (the branch) | 38.3 / 25.0 / 35.0 | 8.1 | Crown **37%** (miss) | Crown 52% | Clans **67%** (miss) |
| on, without the command rule | 35.8 / 25.0 / 38.3 | 8.3 | not run | not run | not run |

- **In games of three commanders now help:** resting alone drops the Clans to 16.7%; with hired commanders they are back at 25.0% and
  all three are inside the band.
- **In duels they make the Clans too strong:** Crown v Clans goes from 52% to 37% for the Crown, Clans v Candlewake from 48% to 67%
  for the Clans. The Clans' commanders are the cheap ones after my first tuning pass (Warchief 30, Fang-Sworn 15), which was done
  before resting existed.
- **The command rule barely moves computer games** (the two "on" rows are within luck of each other): the computer rarely builds a
  stack big enough to pay. It is a rule for the player's doom-stack, and the duel table above is its evidence.
- **No balance pass was run on this.** I started one (the Clans' commanders back to their design prices) and stopped it when the
  director relayed that Alex has chosen a different Clans fix (the pack feeds after a won battle, sized by the harvest lane) and that
  long benches per tweak are to stop. Median length is 25 turns in all three rows. Quiet late turns were not measured.
- **Simulator problems: 0** in all three rows.


## What is not done

- **The march traits are barely measured.** The computer hires the dear kind only when rich, so Baggage Train, Lick Wounds and Trimmed
  Wick have rules, tests and Codex pages but almost no bench games behind them. A person will be the first to really use them.
- **The cheap kinds are thin.** Shield Wall, Berserk and Pall on a fighter in the back line do nothing until the line is gone. They are a
  cheap +2 morale and a name; if that is not enough, give each a small march trait of its own.
- **A hire where every army is led still arrives alone**, but the recruit list now says so before you pay.
- **Fog:** a rival's commander is shown by kind, never by name. **Hot-seat:** nothing special was needed; each seat's card names its own.
- **3D:** the new kinds use whatever figure the board gives an unknown commander id; I did not look at them in a battle.
- **Two tests fail on this branch that are the playnotes lane's** (they fail on its own head 9dca90c): `test_mvp3_polish` (the Armies
  button is not in `TableHud.SYSTEM_ORDER`) and `test_codex_links_ui` (the GoldLabel hover does not end with its Codex line).
- **Godot 4.7:** built and tested on 4.5.1 only. The only editor-written files committed are the `.uid` files 4.5.1 writes beside each
  new script, as the repo already does.
