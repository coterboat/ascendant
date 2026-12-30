# Cloud run 2026-12-22: varied neutrals, Noonmarks and a bigger map (lane NEUTRALS)

> **30 December: Landmarks are on in every new game.** Alex: "go ahead and turn those on and use the pictures." All 13 pictures of `review/landmarks` are
> in the game (`assets/ui/landmarks`, `assets/ui/hosts`), and the Counting Stones stand on their land. Where this note says "off by default", that was 22 December.

Branch `claude/ascendant-neutrals-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green there).
The ask, Alex's words after a game he called a stomp: "Perhaps garrisons would go a little bit of ways to do that. Also, larger maps
with more varied neutral defenders, like having, instead of just being a simple speed bump, having some neutral threats over really
good provinces take a really long time to get enough armies to be able to defeat." And later: "I would also be interested to see what
sort of random map generation mechanics would look like."

## HANDOFF (kept current)

- **Latest (12-23, fourth brief):** the play branch (c11f572) is merged into this lane; landmarks pay deeds in a two-tracks game; a
  find is a panel for its finder; new lands come in three sizes. See "12-23, fourth brief" below. **Suite:** on the merge (bb11056) the whole suite, 2,947 passed, 0 failed. On the
  bigger lands (3e225ed and the two commits after it) the whole suite again: 2,949 passed, 2 failed, both the new game screen
  30 pixels too wide at 1280 x 720 because of the picker's longer entries; the entries were shortened and the 34 test files that
  use the new game screen or the generator were run again on the final tree: 438 passed, 0 failed. Compile check 762 scripts, 0 failed.
  **Final tree (cfb3e92, the Noonmarks moved and the large wheel thinned): the whole suite, one clean run, 2,952 passed, 0 failed,
  271 files.** After it only this log and pictures 16-19 changed.
- **For Alex (12-23): how the factions line up on 180 generated lands** is its own section near the end: Candlewake behind (20%), Crown 42%, Clans 36%; seats even.
- **Earlier (12-23):** landmarks and guardian hosts are built behind Neutrals: Landmarks; see "12-23, third brief" below. Code head 6dc2068, suite 2,688 passed, 0 failed.
- **State:** built, playable, pushed, **off by default**. As a rule it does what was asked: with the new neutrals games of three run a
  little longer (median 27 turns on Noonfork, 25 today), the first Noonmark's guard is broken around turn 17 and never by turn 8 there, and
  Noonmarks then change hands more than twice a game. **It fails the balance band as measured between computers:** the Clans win
  13% on Noonfork (25% today; 19% with their pending build fix) and the Crown 56% on Highnoon. See "The bench" and For Alex 1 and 2.
- **Suite:** 2,675 passed, 0 failed, the whole suite, on 650b1e4 (run on a copy of the tree). Compile check 687 scripts, 0 failed.
  After it only this log, the pictures, the bench rows, `tools/autoplay/prize_stats.py` and one label in
  `tools/autoplay/three_way.gd` changed (the four test files that use that tool were rerun: 40 passed).
- **To see it:** New game. Under "Independents" set the small picker to "Neutrals: Varied". Start. Every neutral province has pips
  under its name (1 to 4) and Thornvale and Wildmoor wear a gilt sun. Click one for its line. For the big map pick "Highnoon" in Map
  (it needs the Candlewake box ticked for a third player, or play it with two).
- **To see the bigger lands:** New game, Map: "Medium land, two" (or "Large land, three", and so on; "New land for two" is the small one of always). "New seed" makes another.
  Set Neutrals to Varied or Landmarks for holders and Noonmarks on it.
- **Next, if picked up:** (1) the Clans: bench again once Alex has decided on the Clans' build fix and the pace and provdef lanes are
  merged; nothing in this lane's data alone moved them (see For Alex 1 for the pair of changes that came nearest). (2) Highnoon favours the Crown and starves the Candlewake: see For Alex 2.
  (3) The announce lane hooks `prize_taken`. (4) Art for the four new fighters, if Alex wants them to look their part.

**What is in, and how to turn each on or off.**

| what | where | default | to change |
|---|---|---|---|
| five kinds of neutral holder, each with a trait | `data/neutrals.gd`, `rules/neutral_rules.gd` | **off**: a new game is the game as it ships | New game, under Independents: "Neutrals: Varied" (or `NewGameScreen.NEUTRALS_DEFAULT = "varied"`) |
| Noonmarks (prize provinces) under a Noonwatch | the same files | with Varied or Shuffled | the same picker |
| "Shuffled": the same kinds dealt from the game's seed | `NeutralData.plan` | off | the same picker |
| Highnoon, a 28-province map for three | `data/maps/highnoon.gd` | in the Map picker, third; the Twin Isle stays the default | pick it; it always has its own holders and Noonmarks |
| kinds and Noonmarks on a "New land" | the same rule, from the land's shape | with Varied or Shuffled | the same picker |
| the computer values a Noonmark | `AIPlayer.PRIZE_RESEARCH_GOLD`, `NeutralRules.prize_worth` | on (nothing to value in a game as it ships) | set the constant to 0 |
| bench switches | `ASCENDANT_NEUTRALS=varied`, `ASCENDANT_MAP3=highnoon` | | `tools/autoplay/bench.sh`, `prize_stats.py` |

A game made as it ships saves byte for byte what it did (`tests/test_neutrals.gd`, first test); a game with kinds saves two more
fields on a province (`hold`, `prize`) and one on the game (`neutrals`), each only when set.

**Tools made here:** `tools/balance/neutral_odds.gd` (what army each kind takes, by gold), `tools/balance/land_fairness.gd` (seat by
seat numbers for any map and set), `tools/shots/neutral_shots.gd` (the pictures), `tools/autoplay/prize_stats.py` (when prizes fell).

**Traps.**
- The tier pips are the kind's, fixed; the forecast is the truth. A wounded Free Hold still shows its pips.
- Sworn Vassals passes a Noonwatch by, but still takes a Hearth Town or a Den without a fight (as it took a rich hold before).
- A map whose rows name `hold` or `prize` (Highnoon) has them in every game with independents, whatever the picker says.
- `MapRegistry.land_extent` is new: the baked land is 1200 x 800 on the old maps and 1300 x 1060 on Highnoon. Anything in `world3d`
  that sizes itself by the land must read `terrain.extent`, not the old constant.
- The suite takes about an hour on a four-core box when a bench or a screenshot runs beside it. Run it on a copy of the tree.
- A bench row's `"map"` says "noonfork" for a game played on a new land (`ASCENDANT_MAP=new` swaps the map inside the simulator);
  go by the run's folder.
- **Merging with the provdef lane** will conflict in the files both touch: `rules/turn_resolver.gd` (the capture phase),
  `ui/cards/province_card.gd`, `world3d/board_overlay.gd` (the plate's marks row), `ui/new_game_screen.gd`, `tools/autoplay/simulator.gd`,
  `tests/test_fog_report.gd`, `ui/chronicle/chronicle_model.gd`. Each side only adds lines there; keep both. Its levy is 0-4 fighters
  of 6 hit points; this lane's weakest holder is three of 8-16, so a levy sits under tier 1 as intended.

## For Alex

Each is a choice, my pick, and how to undo it.

1. **Turn the new neutrals on for your next game, but don't make them the default yet.** They do what you asked for: a Noonmark is
   not takeable early (a start army's forecast is 0%; it takes about 230 gold of troops in one army), the first one falls around
   turn 17, and it is then fought over. But between computers the Clans drop from 25% of games of three to 13%, because they stop
   growing after turn 4 and their unguarded land is taken. Making the Den and the Town weaker did not help them (13% again) and gave
   the Crown 52%. **The Clans fix the land lane already put to you (their two weak builds take Heavy Tithes) helps but is not
   enough alone:** Crown 36, Clans 19, Candlewake 42 over 120 games. With that fix *and* the lighter Den and Town it was Crown 42,
   Clans 25, Candlewake 33, but over only 60 games. **My pick: play it now; don't make Varied the default until the Clans are
   fixed.** If you say yes to the Clans fix, the lighter Den and Town are two numbers (`"size"` 4 and 5 in `NeutralData.KINDS`) and
   need a 120-game run before anyone trusts them. On: the picker, or `NewGameScreen.NEUTRALS_DEFAULT = "varied"`.
2. **Highnoon is playable and not fair between the factions yet.** Seats are fair (35 / 33 / 32%), the factions are not: Crown 56%,
   Clans 27%, Candlewake 17%, median 32 turns. The Candlewake's armies burn down on the longer marches (their capital falls to a
   smaller army than they had elsewhere in 28 games), and long, rich games suit the Crown. **My pick: play one game on it for the
   feel of the map, and treat its balance as open until the pace lane is merged.** It is in the Map picker; the Twin Isle is still the default.
3. **Guardians mend completely, every turn.** That is what makes a Noonmark take an army and not patience. The other way (they
   keep their wounds like a Free Hold) lets you throw three small armies at one over three turns. **My pick: mend.** To change:
   the Noonwatch's `"trait"` in `NeutralData.KINDS` (`""` is "keeps its wounds", `"lick"` heals the living only).
4. **Every neutral stays put.** The bandits tax their neighbours (2 gold a turn from each owned province beside them); nothing roams.
   **My pick: keep it so in this pass.** A roaming neutral army needs pathing, fog, forecasts and the computer's defence.
5. **What a Noonmark pays: 4 gold and 2 research a turn** (8 and 4 in the middle of Highnoon). The lore says 2 research; the gold is
   mine, so a game without paths still has a prize. Numbers: `NeutralData.PRIZES`.
6. **The computer does not go out of its way for a Noonmark.** It counts one's worth when choosing among neighbours and never
   attacks a guard under its usual odds (70%). I tried letting its main army leave its road for one: prizes fell four turns
   sooner and the Crown went from 41% to 55% on the same seeds, so I took it out. A person who plans for a Noonmark will get there
   before a computer does.
7. **Sworn Vassals can still talk a Hearth Town or a Den into joining without a fight**, as it could a rich hold before. Only the
   Noonwatch refuses. If a walled town swearing fealty feels wrong, it is one line (`NeutralRules.never_swears`).
8. **The four new fighters have no art.** Tollmen wear the Hill Slingers' figure, Elkhorns the Wildkin's, Town Watch and Noonwardens
   the Free Spears'. I spent no Ludo credits. If you want them to look their part, that is a small art batch (four units, five poses).
9. **Random maps: you already had a generator; it now places the kinds and the Noonmarks too.** See "Random maps" and
   `10_three_new_lands_varied.jpg`. "Shuffled" in the picker deals the kinds differently each game on the same map
   (`11_twin_isle_varied_and_two_shuffles.jpg`). On generated lands the Noonmark falls too early in about one game in eight, so
   treat "New land" with Varied as something to look at, not yet to balance by. Bigger generated lands: built 12-23, see the fourth brief.
10. **The land win on Highnoon is the same two thirds: 19 of 28.** 102 of 120 computer games there ended by land. I did not move it.

## What exists (what I found before building)

- **The map you played** is the Twin Isle (`data/map.gd`): 14 provinces, made for two, its halves mirrored. The three-seat map is
  Noonfork (18). A seed generator was already in the game ("New land for two / three" in the Map picker: 14 to 21 provinces, each
  seat's side alike).
- **Maps are not painted.** A map is a list of provinces (terrain, gold, roads, capital, fort) and one point each; the land, coast,
  borders, roads and villages are drawn from the points by code. A new map costs no art. **Ludo credits spent by this lane: 0 of 200.**
- **Neutrals before this lane:** every neutral province held 3, 4 or 5 Free Holds fighters by its gold, with a Hold Captain from 8
  gold. They never move, recruit or heal. A lost attack destroys the attacker and the garrison keeps its wounds.
- **The forecast and the computer** already read the real garrison, so a stronger neutral is forecast and respected without new
  work, as long as its strength is in its fighters. That is why every kind here differs by roster and by what it does *between*
  attacks, and none has a hidden battle bonus.
- **The land win** needs two thirds of all provinces, rounded up, held two turn ends running, in games of three: 12 of Noonfork's 18.

## The kinds (lore: R3-synthesis §5 and §7; no faction's units are used)

Each kind is a roster and one trait. The trait is what its garrison does between your attacks, which is the difference between
"takes a big army" and "takes patience". A beaten garrison is gone, whatever its kind. Nothing moves, recruits or takes land.

| kind | where the rule puts it | fighters | trait | strength |
|---|---|---|---|---|
| **Free Hold** (today's militia) | everywhere else | 3-5 Free Spears, Hill Slingers or Wildkin, by land and gold | keeps its wounds: wear it down if you like | 1-2 |
| **Toll Company** (the bandits) | the poorest province beside a capital | 3-4: Tollmen (hit hard, break easily) and slingers | **Toll:** each province next to it pays its owner 2 gold less while it stands | 1-2 |
| **Wildkin Den** (the beast lair) | the richest forest away from the capitals | 5-6: Wildkin and Elkhorns (a charging beast) | **Lick wounds:** its living are whole again each turn; the fallen stay fallen | 2 |
| **Hearth Town** (the walled free town) | every neutral fort, so taking it gives you the fort | 7 and a captain: Town Watch (a sturdier shield wall), spears, slingers | **Hearth League:** the neighbours send help: one fallen fighter returns each turn | 3 |
| **Noonwatch** (the sacred site) | over a Noonmark | 13 and a captain (18 at a High Noonmark): Noonwardens, Town Watch, Elkhorns, slingers | **Stand again:** whole again each turn, the fallen too. Never swears fealty | 4 |

The four new fighters (Tollmen, Elkhorns, Town Watch, Noonwardens) wear the nearest Free Holds figure and portrait
(`NeutralData.UNIT_TYPES`, "look"). They have no art of their own.

**Decisions I was asked to state.**
- **All neutrals stay put.** The Toll Company's "raid" is a tax on its neighbours, not a moving army. A roaming neutral army is a
  system (pathing, fog, the computer's defence, the forecast of who arrives where), not a tweak.
- **Prize guardians mend completely, every turn.** So a Noonmark takes one army that beats its guard outright. Patience does not
  work there, on purpose. An ordinary Free Hold still keeps its wounds, as today, and the Den and the Town sit between the two.
- **The new neutrals are off by default**, behind the picker, so the game you played tonight is still there unchanged.

## The prizes: Noonmarks

The lore already had them: "most Noonmarks sit under a rich hold", "each one held pays +2 research". A Noonmark pays its owner
**4 more gold and 2 more research a turn**; the High Noonmark in the middle of Highnoon pays **8 and 4**. Each has a name from the
lore's list (the Sun-Nail, the Pouring, the Upward Stair, the Halfway Mountain). The rule puts a Noonmark where two rivals are
equally far: Thornvale and Wildmoor on the Twin Isle, the middle ring on Noonfork.

When one changes hands the turn has a public event, **`prize_taken`** (capture phase; numbers: `prize`, `name`, `gold`, `research`,
`first`, `guard`, `turn`), for the announce lane's panel. It already has a Chronicle card and a line in the turn report.

## Maps

- **Highnoon** (`data/maps/highnoon.gd`): 28 provinces for three, Noonfork's wheel with nine provinces to a third and one in the
  middle. Three roads leave each capital. A Noonmark lies on the road between each pair of neighbours, three moves from both, so that
  road is shut until someone breaks its guard; until then every way between two players runs through one of three inner crossroads.
  The High Noonmark is in the middle, four moves from everyone. Capitals are six moves apart (five on the old maps).
- **What it cost:** the data file, and making the baked land's rectangle a per-map value (twelve edits in `world3d`). No art.
- **A large map for more seats was not built.** Seating is made for two or three: three capitals, three factions.
- **The land win on Highnoon** needs 19 of 28 by the same two-thirds rule. I left it at two thirds: 102 of 120 computer
  games on Highnoon ended by land, at a median of 32 turns, so the rule still ends games there. If Highnoon's games should be
  shorter, this is the lever (anything over half still lets only one faction count).

## Random maps

**What was already there.** `data/map_gen.gd` makes a land from a seed for two or three players: it places one part's provinces
(a half or a third), repeats it mirrored or turned so every seat's side is alike, joins provinces by roads only where the drawn
land will touch, thins the roads, and keeps the land only if it is one piece, capitals are 5 or 6 moves apart, each capital has 2 or
3 roads and there are two ways across. Terrain, gold and one fort per part follow. The land is drawn by the same code as the
hand-made maps. A save holds only the seed's id. It was in the Map picker as "New land for two / three".

**What a generator needs in this game, and where each stands now.**

| piece | state |
|---|---|
| the province graph and the points | there (14-16 provinces for two, 18-21 for three) |
| shapes and art | there: drawn from the points; no painted art |
| terrain, gold, forts, start positions | there, alike for every seat by construction |
| neutral kinds and prizes | **new tonight**: `NeutralData.plan` places them from the graph (distance to each capital, forts, forests) on any map |
| fairness checks | by construction (a part repeated); `tools/balance/land_fairness.gd` prints the numbers seat by seat |
| bigger lands | not done: the spacing loop and the board are sized for 21; the per-map land rectangle made for Highnoon is the first half of it |

**The three options, and what I did.**
- **(b) Shuffled contents on the hand-made maps: built.** It fell out of the placement rule almost for free, so it came first. The
  picker's third setting deals the Noonmark, the Toll Company and the Den from the game's seed among the provinces that qualify, the
  same on every side. `11_twin_isle_varied_and_two_shuffles.jpg`: the rule's Twin Isle, then seeds 11 and 12 (on 11 the Noonmarks
  are in the southern woods and a Den holds the crossroads).
- **(a) Generated graph and contents: built at today's sizes.** "New land" with Neutrals on Varied or Shuffled.
  `10_three_new_lands_varied.jpg`: seeds 1, 2 and 3 for three players, 21 provinces each.
- **(c) Both** is what the branch has. **Larger generated lands** are the part I did not build.

**Fairness numbers** (`land_fairness.gd`; every seat reads the same because every side is the same land; the bench below says how
the factions do on it):

| map | neutrals | provinces, roads | capitals apart | Noonmarks | per seat: moves to a Noonmark / gold within 2 moves / strength on it / easiest first step |
|---|---|---|---|---|---|
| The Twin Isle | varied (4 hold, 2 toll, 2 den, 2 town, 2 noonwatch) | 14, 19 | 5 | 2 | 2 / 41 / 13 / 1; 2 / 41 / 13 / 1 |
| Noonfork | varied (3 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 18, 24 | 5-5-5 | 3 | 3 / 30 / 8 / 1; 3 / 30 / 8 / 1; 3 / 30 / 8 / 1 |
| Highnoon | varied (12 hold, 3 toll, 3 den, 3 town, 4 noonwatch) | 28, 39 | 6-6-6 | 4 | 3 / 41 / 10 / 1; 3 / 41 / 10 / 1; 3 / 41 / 10 / 1 |
| The Grey Strand (wilds3-1) | varied (6 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 21, 27 | 6-6-6 | 3 | 3 / 31 / 9 / 2; 3 / 31 / 9 / 2; 3 / 31 / 9 / 2 |
| The Green Fells (wilds3-2) | varied (6 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 21, 27 | 6-6-6 | 3 | 3 / 29 / 7 / 1; 3 / 29 / 7 / 1; 3 / 29 / 7 / 1 |
| The Hollow Fells (wilds3-3) | varied (9 hold, 3 toll, 0 den, 3 town, 3 noonwatch) | 21, 27 | 6-6-6 | 3 | 3 / 30 / 8 / 2; 3 / 30 / 8 / 2; 3 / 30 / 8 / 2 |
| The Twin Isle, seed 11 | shuffled (4 hold, 2 toll, 2 den, 2 town, 2 noonwatch) | 14, 19 | 5 | 2 | 2 / 41 / 13 / 1; 2 / 41 / 13 / 1 |
| The Twin Isle, seed 12 | shuffled (4 hold, 2 toll, 2 den, 2 town, 2 noonwatch) | 14, 19 | 5 | 2 | 2 / 41 / 13 / 1; 2 / 41 / 13 / 1 |
| Noonfork, seed 12 | shuffled (3 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 18, 24 | 5-5-5 | 3 | 3 / 30 / 8 / 1; 3 / 30 / 8 / 1; 3 / 30 / 8 / 1 |

Saves and replays stay deterministic: the placement is written on the game's provinces when the game is made, from the game's
seed, and nothing is dealt again on load (`tests/test_neutrals.gd`).

**The bench on generated lands** (60 games of three, a new land from each game's seed, Varied): Crown 52%, Clans 23%, Candlewake
23%, median 29 turns, seats 23 / 43 / 32%. **The first Noonmark falls too early there:** median turn 11, and by turn 8 in 7 of 60
games, which is the "speed bump" line. On a generated land the rule's most contested province can sit three moves from a capital
with rich land on the way. The fix is in the rule (a floor on the distance, or a bigger guard on small lands); I did not build
it. There is no same-night bench of new lands as they ship to compare the factions with (12-21 had the Clans at 30% there).

## The bench

Every game is computers at Normal in every seat with every system on, the same seeds and harness as the other lanes
(`tools/autoplay/bench.sh`; games of three with the win by land on). Rows: `docs/bench-1222/neutrals/`. "Today" is this branch's
base with the neutrals as they ship (`docs/bench-1222/harvest/today`, `docs/bench-1222/pairs_neither.md`). No game in any run
broke an invariant or raised an error.

### Games of three (band 25-40% each)

| run | games | Crown / Clans / Candlewake | median length | first Noonmark's guard broken: median turn (earliest) | by turn 8 | never | changed hands after | out first: Crown / Clans / Candlewake |
|---|---|---|---|---|---|---|---|---|
| Noonfork, today | 120 | 35 / 25 / 37 | 25 | no prizes | | | | 16 / 19 / 23 |
| **Noonfork, Varied** | 120 | 41 / **13** / 45 | 27 | 17 (12) | 0 | 4 | 282 times | 15 / 48 / 25 |
| Noonfork, Varied, the Clans' build fix on | 120 | 36 / 19 / 42 | 30 | 17 (12) | 0 | 3 | 379 times | 19 / 34 / 23 |
| Noonfork, Varied with a lighter Den and Town (tried, 60 games) | 60 | 52 / 13 / 35 | 27 | 17 (11) | 0 | 0 | 156 times | 6 / 16 / 9 |
| the same, the Clans' build fix on (tried, 60 games) | 60 | 42 / 25 / 33 | 27 | 16 (9) | 0 | 0 | | 7 / 17 / 16 |
| **Highnoon** | 120 | **56** / 27 / **17** | 32 | 16 (7) | 1 | 1 | 313 times | 12 / 44 / 43 |
| New lands for three (a new one each game), Varied | 60 | 52 / 23 / 23 | 29 | 11 (7) | **7** | 1 | 246 times | 10 / 22 / 18 |

Seats on Highnoon: 35 / 33 / 32%. On Noonfork with Varied: 31 / 38 / 31%. The maps are fair to seats; the factions are what moves.

### One on one on the Twin Isle, Varied (band 40-60%), seeds 1-30 each way

| pair | today | Varied | median length today, Varied | first Noonmark's guard broken: median (earliest) | by turn 8 | never |
|---|---|---|---|---|---|---|
| Crown - Clans | Crown 53% | Crown 56% | 20, 24 | 13 (8) | 5 of 60 | 5 |
| Crown - Candlewake | Crown 42% | **Crown 70%** | 22, 26 | 14 (9) | 0 of 60 | 2 |
| Clans - Candlewake | Clans 37% | Clans 60% | 20, 25 | 14 (8) | 3 of 60 | 3 |

### Reading it

- **The prize does its job.** A guard is first broken around turn 13-17, in a game of 24-32 turns: the midgame. It fell by turn 8
  in 9 of the 420 games on the hand-made maps (all but one on the Twin Isle, where a Noonmark is two moves from a capital and a
  duel's whole treasury goes into one army), and never fell in 15 of them. After the first break a Noonmark changes hands two or
  three times a game. On generated lands it is too early: by turn 8 in 7 of 60 (see "Random maps").
- **Games are longer:** 2 turns on Noonfork, 4 to 5 in duels on the Twin Isle, and Highnoon runs 32.
- **The Clans, in games of three.** Traced over 18 games: they take land fastest in turns 1-4 (3.4 neutral provinces against the
  others' 2.1), then take almost none (0.06 in turns 5-8; 1.06 today), because what is left near them is a Town, a Den or a
  Noonwatch and their computer sends small detachments while its main army marches on a rival. Their unguarded land is then
  walked into (52 provinces lost undefended in those games; the others lost 21 and 23). They are out first in 48 of 120 games (19 today).
  In duels they are fine (44% against the Crown, 60% against the Candlewake).
- **What I tried for them, in this lane's own data and computer code** (rows `tried_*`):
  - Den and Town cut to about a rich Free Hold's strength: Clans 13% again, Crown up to 52% (60 games). Put back.
  - The computer's main army leaves its road for a Noonmark it can take: prizes fall four turns sooner (median 13), but the Crown
    wins 55% on the same 49 seeds (41% without). Taken out.
  - The land lane's Clans fix, already waiting for Alex (`ASCENDANT_BUILDS=tithes`, `RulerRules.tithed_clans`): 36 / 19 / 42 over
    120 games with the Den and Town as shipped here; 42 / 25 / 33 over 60 games with the lighter ones. So the two together are the
    nearest thing to the band that I measured, on half the games.
- **The Candlewake.** Strongest on Noonfork (45%: they break the first guard in 82 of 116 games), weakest on Highnoon (17%) and in
  Varied duels (30% against the Crown, 58% today). Longer marches and longer games cost a faction whose armies burn down. That is
  a faction question for the pace and harvest work, not something neutral data should hide.
- **The provdef lane reports the same shape** with its levies (Clans 17.5%). Neither lane's rule is the cause alone: the Clans'
  computer does not hold land, and any rule that makes land harder to take early shows it.

### What each kind takes (`tools/balance/neutral_odds.gd`)

The forecast's win rate of a faction's start army with its commander plus that much gold of its ordinary recruits, in one army,
attacking the garrison on its usual ground (60 battles a cell; no ruler, no magic). A turn's income is about 25 to 45 gold early.

| holder | faction | +0 | +30 | +60 | +100 | +150 | +200 | +260 | +330 | +400 | +500 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| hold hills 6 | kingdom | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| hold hills 6 | beasts | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| hold hills 6 | candlewake | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| hold plains 9 | kingdom | 27% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| hold plains 9 | beasts | 43% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| hold plains 9 | candlewake | 30% | 98% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| toll hills 5 | kingdom | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| toll hills 5 | beasts | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| toll hills 5 | candlewake | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| den forest 7 | kingdom | 3% | 77% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| den forest 7 | beasts | 0% | 93% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| den forest 7 | candlewake | 2% | 90% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| town hills 8 | kingdom | 0% | 3% | 83% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| town hills 8 | beasts | 0% | 30% | 97% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| town hills 8 | candlewake | 0% | 2% | 75% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| noonwatch forest 6 noonmark | kingdom | 0% | 0% | 0% | 0% | 0% | 18% | 97% | 100% | 100% | 100% |
| noonwatch forest 6 noonmark | beasts | 0% | 0% | 0% | 0% | 8% | 92% | 100% | 100% | 100% | 100% |
| noonwatch forest 6 noonmark | candlewake | 0% | 0% | 0% | 0% | 5% | 82% | 100% | 100% | 100% | 100% |
| noonwatch plains 9 high_noon | kingdom | 0% | 0% | 0% | 0% | 0% | 0% | 15% | 98% | 100% | 100% |
| noonwatch plains 9 high_noon | beasts | 0% | 0% | 0% | 0% | 0% | 0% | 77% | 100% | 100% | 100% |
| noonwatch plains 9 high_noon | candlewake | 0% | 0% | 0% | 0% | 0% | 3% | 88% | 100% | 100% | 100% |

## Pictures (`docs/cloud-run-1222-neutrals-shots/`)

Made by `tools/shots/neutral_shots.gd` on this box's software renderer (the white dots are its trees). I looked at every one.

| picture | shows | what is still wrong |
|---|---|---|
| `1_twin_isle_start.jpg` | the Twin Isle, turn 1, Varied: pips under every neutral name, a gilt sun and four red pips on Thornvale and Wildmoor | the pips are small at this zoom; one pip and "no pips yet" are easy to confuse |
| `2_card_noonwatch.jpg` | Thornvale's card: garrison 13 and a Hold Captain; "Noonwatch, strength 4 of 4: whole again each turn, the fallen too. The Sun-Nail (Noonmark): +4 gold, +2 research a turn." | the line takes three rows of the card; the garrison's fighters at the bottom show letters, not portraits: the picture was taken before they borrowed the Free Holds' (they do now) |
| `3_card_hearth_town.jpg` | Stonegate's card: "Hearth Town, strength 3 of 4: one fallen returns each turn." | the trait's full sentence is only in the hover |
| `4_card_toll_company.jpg`, `5_card_wildkin_den.jpg` | the other two kinds' cards | the Toll Company's card does not say which of your provinces it is taxing; the taxed province's income hover does |
| `6_new_game_picker.jpg` | the new game screen with "Neutrals: Varied" at the end of the Independents row | it is small, and nothing says it is new |
| `7_noonmark_taken_rival_view.jpg` | the Crown's screen on turn 14 of a computer game: the Clans hold Thornvale (blue, a sun, no pips) | nothing on this screen says a Noonmark fell; the headline is about the player's capital |
| `8_noonmark_taken_own_view.jpg` | the Clans' screen the same turn: "Battle of the turn: Thornvale", 23 fighters against 14, 7 lost | the headline says "province taken", not that it is the Sun-Nail: the announce lane's panel should carry `prize_taken` |
| `9_highnoon_start.jpg` | Highnoon, turn 1, the whole map | crowded at full zoom-out: 28 name plates; fine one step in |
| `10_three_new_lands_varied.jpg` | three generated lands for three (seeds 1-3) with the kinds and Noonmarks placed | cropped from three screens; the left capital's plate is cut on the first |
| `11_twin_isle_varied_and_two_shuffles.jpg` | the rule's Twin Isle beside two shuffles | the east half is under fog, so only its pips show |

## 12-23, second brief: two more test maps, the guard by distance, the shared check

After the first final note the director asked for: the landmarks design (the last section, sent, waiting for a yes), two more
fixed maps for three of other shapes, and a fix for the Noonmark falling by turn 8 on generated lands. From here balance is read
with the pace lane's shared tool (`tools/balance/check.py` on `claude/ascendant-pace-1222`), not 120-game rows.

**State:** head d61ab49 for code; **suite 2,678 passed, 0 failed** on it (the whole suite, on a copy). After it only this log,
bench rows and `tools/balance/land_fairness.gd` (terrain columns) changed.

**Two test maps** (both wheels like Noonfork, so every corner is the same land and no capital-swapped copy is needed; both name
their own holders and prizes; both in the Map picker after Highnoon; `tests/test_maps_fixed_three.gd`):
- **Longmarch** (`longmarch`, 21 provinces): a ring with no middle. The only road between two neighbours runs through one walled
  gate town, so each player has two fronts and every war is at a chokepoint. Capitals 6 apart. Each player's Noonmark is behind
  its own capital: a prize that is yours to break, not contested.
- **Broadmead** (`broadmead`, 28 provinces): Highnoon's points with twelve more roads (51), every province small and poor and held
  by three fighters, no fort but the capitals, and one rich High Noonmark in the middle. The opposite of Longmarch.
- Cost: two data files; no art.

**Fairness, with terrain** (`land_fairness.gd` now prints plains-forest-hills within 2 and within 4 moves of each capital):

| map | neutrals | provinces, roads | capitals apart | Noonmarks | per seat: moves to a Noonmark / gold within 2 moves / strength on it / easiest first step / plains-forest-hills within 2, within 4 |
|---|---|---|---|---|---|
| Noonfork | varied (3 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 18, 24 | 5-5-5 | 3 | 3 / 30 / 8 / 1 / 1-1-2, 2-5-4; 3 / 30 / 8 / 1 / 1-1-2, 2-5-4; 3 / 30 / 8 / 1 / 1-1-2, 2-5-4 |
| Highnoon | varied (12 hold, 3 toll, 3 den, 3 town, 4 noonwatch) | 28, 39 | 6-6-6 | 4 | 3 / 41 / 10 / 1 / 1-2-3, 3-5-7; 3 / 41 / 10 / 1 / 1-2-3, 3-5-7; 3 / 41 / 10 / 1 / 1-2-3, 3-5-7 |
| Longmarch | varied (6 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 21, 27 | 6-6-6 | 3 | 1 / 34 / 10 / 1 / 1-2-2, 1-3-5; 1 / 34 / 10 / 1 / 1-2-2, 1-3-5; 1 / 34 / 10 / 1 / 1-2-2, 1-3-5 |
| Broadmead | varied (21 hold, 3 toll, 0 den, 0 town, 1 noonwatch) | 28, 51 | 6-6-6 | 1 | 4 / 28 / 6 / 1 / 3-2-1, 6-4-5; 4 / 28 / 6 / 1 / 3-2-1, 6-4-5; 4 / 28 / 6 / 1 / 3-2-1, 6-4-5 |

Every seat reads the same on every map, terrain included. So the Crown's lead on the bigger maps is not its corner.

**The shared check tier** (30 games of three a map, Standard pace, Varied, win by land on; played on a local scratch merge of the
pace lane's f3c56e7 into d61ab49, not pushed):

```
noonfork                30 games | Crown 43% (out, could be luck), Clans 17% (out, could be luck), Candlewake 40% | median 25 turns, decided 17.5, 0 at the cap | rival battles 4.5 a game | quiet last-third turns 42% | problems 0   [12 from the cache]
highnoon                30 games | Crown 53% (out, could be luck), Clans 13% (out, could be luck), Candlewake 33% | median 31 turns, decided 17.5, 0 at the cap | rival battles 11 a game | quiet last-third turns 40% | problems 0
longmarch               30 games | Crown 47% (out, could be luck), Clans 13% (out, could be luck), Candlewake 37% | median 28.5 turns, decided 14, 1 at the cap | rival battles 4 a game | quiet last-third turns 55% | problems 0
broadmead               10 games | Crown 80% (OUT), Clans 0% (out, could be luck), Candlewake 20% (out, could be luck) | median 37.5 turns, decided 19.5, 0 at the cap | rival battles 13 a game | quiet last-third turns 60% | problems 0   [STOPPED EARLY after 10 of 30: Crown 8 of 10 is clearly out of band]
pooled (4 maps)        100 games | Crown 51% (OUT), Clans 13% (OUT), Candlewake 35% | median 30 turns, decided 16, 1 at the cap | rival battles 7 a game | quiet last-third turns 47% | problems 0
cost: 25.1 minutes on the clock now; the games took 66.4 process-minutes when they were played (noonfork 22 s a game, highnoon 55 s a game, longmarch 37 s a game, broadmead 54 s a game)
```

- No rule problems on any map. The Clans are low everywhere (13-17%) and the Crown high on everything bigger than Noonfork; both
  are with the harvest and tech tree lanes as faction questions.
- **Broadmead is the clearest reading of the Crown question:** it is the plains-heavy map (6 plains within four moves of a capital
  against Highnoon's 3 and Noonfork's 2) and the Crown won 8 of the 10 games played before the tool stopped it as clearly out of
  band. That fits the pace lane's guess that the Crown's per-province and per-plains gold scales with the land. It is a test map
  doing its job, not a map to balance by hand.
- Longmarch has the most quiet late turns (55%): with one gate between each pair, a war that stalls at a gate stays stalled.
- The merge needed hand work in `rules/game_state.gd` (`_finish` takes both lanes' new arguments) and `rules/province.gd` (one
  doubled line); the rest was both sides adding lines.

**The guard by distance** (`NeutralData.GUARD_FAR`, `GUARD_NEAR`; `Province.guard`, saved only when set): a Noonwatch the rule
places has 2 more fighters for each move it stands nearer than 4 to a capital, so 15 three moves out (Noonfork, new lands) and 17
two moves out (the Twin Isle). A map that names its own prizes keeps their size. On generated lands, seeds 1-30: the first guard
was broken by turn 8 in **1 game of 30 (5 before, on the same seeds)**, median turn 11.5 (10.5), earliest 8 (7). It is still
earlier there than on the hand-made maps. Rows: `new_lands_varied_deeper_guard_seeds_1-30.jsonl`. Not re-measured: Noonfork and
the Twin Isle with the deeper guard (the 120-game rows above were played with 13).

**Not done from the director's earlier notes:** the Noonwatch mending by half (it is in the design as a number on the host, not
built or measured); per-kind spoils (the same); battles a game and quiet turns in my own 120-game rows (the check tier's lines
above carry them).

## 12-23, third brief: landmarks and guardian hosts, built (the director's yes; names are proposals for Alex)

**State:** built behind **Neutrals: Landmarks** (the fourth setting of the picker beside Independents), off by default: every other
game plays and saves exactly as before. **Suite: 2,688 passed, 0 failed**, the whole suite, on 6dc2068 (one clean run on a copy, nothing else on the box). After it only this log and its pictures changed.

**To see it:** New game, set the picker to "Neutrals: Landmarks". A gilt sun on a province's plate is a landmark; click it: one line
for who holds it, one for what it gives (`12_landmarks_barrowfield_card.jpg` was taken before the two lines were split;
`13_landmarks_noonmark_card.jpg`). Bench it: `ASCENDANT_NEUTRALS=landmarks`.

### What is built

| piece | where | what it does |
|---|---|---|
| guardian hosts | `data/hosts.gd` | a named set piece: a fixed core plus slots dealt from its own pool by the game's seed. Toll Company, Wildkin Den, Hearth Town, Stonewardens, Barrow Watch, Noonwatch, the Last Marshal's host (unique: the Halfway Mountain) |
| mending by halves | `mend: "half"` on a host | each turn end a wounded fighter gets back half of what it lacks and half the fallen return: two attacks close together wear it down, a pause makes it whole. The Noonwatch is on it (it was "all") |
| spoils | `spoils` on a host | a Free Hold, a Toll Company and a Wildkin Den leave none: beating one relights no flame and feeds no Harvest, and the battle's line and the hover say "Nothing to harvest here" |
| strongbox | `strongbox` on a host | the Toll Company's pays its breaker 12 gold, the Last Marshal's 20 |
| restless | `restless` on a host | from turn 12 a strong host nobody has broken gains a fighter every 4 turns, up to 3, and everyone is told: a wall nobody attacks gets a clock |
| landmarks | `data/landmarks.gd` | Noonmark (4 gold, 3 research a turn), the Halfway Mountain (8 and 3), the Counting Stones (3 research), the Old Moot Ground and the Barrowfield (2 gold each, and they speak to one people) |
| the Clans' site | the Old Moot Ground | Clans armies that end a quiet turn on it as its owner are whole again |
| the Candlewake's site | the Barrowfield | Candlewake armies that end a quiet turn on it as its owner gain a flame |
| hidden landmarks | `GameState.sites` | a hold's ledger (10 research once) and the Elk-run (3 gold a turn), found by whoever wins a battle for the province; a buried noonstone (1 research a turn), found by owning the province 4 turn ends running. A player's view never carries where they are |
| placement | `LandmarkData.overlay` | laid over the holder the rule already put there, so every seat's side is alike: the Noonwatch's province is the Noonmark, a fort's the Barrowfield, the Den's the Moot Ground with the Elk-run hidden in the same woods, a hills Free Hold away from the capitals the Counting Stones, the Toll Company's a buried noonstone, the rich Free Hold beside a capital a ledger |
| events | `rules/neutral_rules.gd` | `landmark_found`, `host_broken`, `host_grew`, `landmark_rested`, and `prize_taken` now for any landmark. Sent to the announce lane as Herald rows; this branch gives them Chronicle cards |
| the Codex | "Landmarks and guardian hosts" | the rest of the words: the card keeps to two lines |
| the computer | `NeutralRules.prize_worth` | counts a landmark's gold and research when choosing among neighbours; attacks a host only at its usual odds |

### What each host takes (`tools/balance/neutral_odds.gd -- --hosts`; three deals each, the start army plus that much gold in one army)

| holder | faction | +0 | +30 | +60 | +100 | +150 | +200 | +260 | +330 | +400 | +500 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Toll Company (3 fighters) | kingdom | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Toll Company (3 fighters) | beasts | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Toll Company (3 fighters) | candlewake | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Wildkin Den (6 fighters) | kingdom | 0% | 82% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Wildkin Den (6 fighters) | beasts | 2% | 98% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Wildkin Den (6 fighters) | candlewake | 0% | 95% | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Hearth Town (7 fighters) | kingdom | 0% | 3% | 77% | 98% | 100% | 100% | 100% | 100% | 100% | 100% |
| Hearth Town (7 fighters) | beasts | 0% | 18% | 97% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Hearth Town (7 fighters) | candlewake | 0% | 0% | 70% | 98% | 100% | 100% | 100% | 100% | 100% | 100% |
| Stonewardens (7 fighters) | kingdom | 0% | 0% | 3% | 82% | 100% | 100% | 100% | 100% | 100% | 100% |
| Stonewardens (7 fighters) | beasts | 0% | 0% | 50% | 97% | 100% | 100% | 100% | 100% | 100% | 100% |
| Stonewardens (7 fighters) | candlewake | 0% | 0% | 5% | 85% | 100% | 100% | 100% | 100% | 100% | 100% |
| the Barrow Watch (7 fighters) | kingdom | 0% | 2% | 60% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| the Barrow Watch (7 fighters) | beasts | 0% | 13% | 97% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| the Barrow Watch (7 fighters) | candlewake | 0% | 0% | 67% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Noonwatch +2 (15 fighters) | kingdom | 0% | 0% | 0% | 0% | 0% | 0% | 55% | 93% | 100% | 100% |
| Noonwatch +2 (15 fighters) | beasts | 0% | 0% | 0% | 0% | 0% | 27% | 95% | 100% | 100% | 100% |
| Noonwatch +2 (15 fighters) | candlewake | 0% | 0% | 0% | 0% | 0% | 25% | 72% | 100% | 100% | 100% |
| Noonwatch +4 (17 fighters) | kingdom | 0% | 0% | 0% | 0% | 0% | 0% | 12% | 77% | 100% | 100% |
| Noonwatch +4 (17 fighters) | beasts | 0% | 0% | 0% | 0% | 0% | 0% | 65% | 100% | 100% | 100% |
| Noonwatch +4 (17 fighters) | candlewake | 0% | 0% | 0% | 0% | 0% | 7% | 67% | 93% | 100% | 100% |
| the Last Marshal's host (18 fighters) | kingdom | 0% | 0% | 0% | 0% | 0% | 0% | 0% | 2% | 67% | 98% |
| the Last Marshal's host (18 fighters) | beasts | 0% | 0% | 0% | 0% | 0% | 0% | 0% | 82% | 100% | 100% |
| the Last Marshal's host (18 fighters) | candlewake | 0% | 0% | 0% | 0% | 0% | 0% | 0% | 45% | 98% | 100% |

A Wildkin Den (tier 2) falls to a start army and 30 gold more, so a turn-12 army takes one with losses, as asked. A Noonwatch
three moves out wants about 260 gold of army in one blow, or less in two blows a turn apart.

### The check: Landmarks on against off (the shared check tier, 30 games a map, Standard pace, land win on; same code, scratch merge)

```
on:
noonfork                30 games | Crown 47% (out, could be luck), Clans 7% (OUT), Candlewake 43% (out, could be luck) | median 29 turns, decided 17, 1 at the cap | rival battles 7 a game | quiet last-third turns 43% | problems 0
highnoon                30 games | Crown 43% (out, could be luck), Clans 23% (out, could be luck), Candlewake 33% | median 31 turns, decided 22.5, 0 at the cap | rival battles 9 a game | quiet last-third turns 41% | problems 1
pooled (2 maps)         60 games | Crown 45% (out, could be luck), Clans 15% (out, could be luck), Candlewake 38% | median 30.5 turns, decided 19, 1 at the cap | rival battles 7.5 a game | quiet last-third turns 42% | problems 1
off (Neutrals: Varied):
noonfork                30 games | Crown 43% (out, could be luck), Clans 17% (out, could be luck), Candlewake 40% | median 25 turns, decided 17.5, 0 at the cap | rival battles 4.5 a game | quiet last-third turns 42% | problems 0
highnoon                30 games | Crown 53% (out, could be luck), Clans 13% (out, could be luck), Candlewake 33% | median 31 turns, decided 17.5, 0 at the cap | rival battles 11 a game | quiet last-third turns 40% | problems 0
pooled (2 maps)         60 games | Crown 48% (out, could be luck), Clans 15% (out, could be luck), Candlewake 37% | median 30 turns, decided 17.5, 0 at the cap | rival battles 9 a game | quiet last-third turns 41% | problems 0
```

- **The Clans' share is the same** pooled: 9 of 60 with Landmarks, 9 of 60 without. By map it moves both ways (Noonfork 2 of 30
  against 5; Highnoon 7 against 4), which at 30 games is noise. Landmarks do not fix the Clans and do not cost them.
- The Crown comes down a little on Highnoon (43% against 53%) and games there are decided later (turn 22.5 against 17.5).
- The one problem in the "on" run was the simulator's hit point ledger not knowing a half-mending garrison (seed 1, turn 9); the
  mending event now says its hit points and the ledger counts them (fixed after this run; not re-run).

### Not built, and why

- **The search order** (a ruler or commander spends a turn searching; one button) and **the sealed stair**: a new order touches the
  order book, saves, the resolver, the computer and the card. Not tonight.
- **Teaching sites** (the Drowned Archive, the Halfway Mountain's pick): they wait for the tech tree lane's lists. The rows carry
  an empty `teaches`.
- ~~Deed currency~~: built on the merged tree (fourth brief): the two sites pay 1 deed a turn in a two-tracks game.
- **The map events with a choice** (a ledger for sale), the **Long Eye** (sight), the **Old Mill**, the **Moot Hall**, **Old Antler**
  (a host that appears when the Elk-run is found), and **the Crown's Reliquary** (last on purpose: the Crown needs nothing more yet).
- **Changed from the design:** the Moot Ground gives the Clans healing, not Elkhorn recruits; the Barrowfield gives the Candlewake a
  flame, not dead to raise (a fort is already a harbour, and the dead only lie in a harvest-design game). The Marshal is a great
  fighter at the head of his host, not a second commander type (the fog and the reports look commanders up by the faction's one type).

### Art (Ludo: 6.5 credits of the 300; balance 1257.5 before, 1251.0 after)

Review Table batch `review/landmarks` (13 candidates, one take each: eight landmark medallions, five host portraits), manifest
`tools/ludo/batches/asc-landmarks.json`. I looked at every one; what is wrong with each is on its item. In short: every medallion
has a dark ring the prompt asked not to have; the ledger shows pseudo-writing; the portraits came out more rendered than flat cel
and on transparent ground; Old Antler reads as a stag. **Nothing is in the game:** a landmark shows the gilt sun and every host
fighter wears a Free Holds figure until Alex has judged them.

### Pictures added

| picture | shows | what is still wrong |
|---|---|---|
| `12_landmarks_barrowfield_card.jpg` (retaken on the merged tree) | the Twin Isle with landmarks; Stonegate's card: "Barrow Watch, strength 3 of 4: half its losses mend each turn." then "The Barrowfield: +2 gold a turn; Candlewake armies resting here gain a flame." | the owner line still reads "held by the Stonegate Barrow Watch" (the garrison's name carries the province's); the garrison is "7 units and a Hold Captain" in grey above, so the card says who holds it twice |
| `13_landmarks_noonmark_card.jpg` (retaken) | Thornvale: a Noonwatch of 17, strength 4 of 4, mends by halves; the Sun-Nail's 4 gold and 3 research on its own line | the same doubled holder line; "Armies here" is cut by the card's height |
| `14_landmark_found_turn.jpg` (retaken) | the Clans' turn 2: the panel "You found a hold's ledger / Found at Bloodfen, after the battle there. / It gives you 10 research, once." | the picture is the panel as the finder sees it when the turn plays; a loaded game does not repeat it, so the tool asked for it by hand. The panel's art is the province medallion (no landmark painting is accepted yet) |
| `15_new_game_landmarks.jpg` | the picker on "Neutrals: Landmarks" | one small picker now carries four settings |

### For Alex, landmarks

1. **Names are proposals:** the Counting Stones, the Old Moot Ground, the Barrowfield, a hold's ledger, a buried noonstone, the
   Elk-run; Stonewardens, Barrow Watch, Archive Keepers, the Last Marshal, Old Antler. Change any in `data/landmarks.gd` and `data/hosts.gd`.
2. **A strong guard now mends by half, not all.** You said you like wearing a strong defender down over two attacks. My pick:
   keep the half. It is one word on the host (`mend`).
3. **Small hosts feed nobody.** A Candlewake army that beats a Free Hold, a Toll Company or a Den relights no flame and raises no
   dead. This is the provdef lane's finding. It only holds in a Landmarks game. My pick: keep; if the Candlewake feel starved early, a Den is the first to give spoils back.
4. **Thirteen pictures are waiting for your verdict** in the Review Table (`review/landmarks`). None is in the game.
5. ~~Discoveries are quiet until the announce lane's panel carries them.~~ Done on the merged tree: picture 14.
6. **Should a ruler or commander be able to search a province?** The design has a "Search: 1 turn" button on their card in a
   province that can hold something, and a sealed stair under the Halfway Mountain that only a search opens. It is a new order:
   the order book, saves, the resolver, the computer and the card all learn it. My pick: yes, but after the landmarks have been
   played once without it; a find by battle or by holding already works. Not built.
7. **Bigger new lands are in the picker; which size should a first game on one be?** Medium (24) plays a median 32 turns
   between computers, large (30 or 32) 38, and two large games in thirty were not over at turn 60. My pick: medium for a first
   look; large when you want the long game you asked for. A large land for three is 30 provinces, not 32: the 3D map draws at
   most 32 and three alike parts cannot make 32. Lifting that limit (to 64) is a change to the map's textures and shaders that I
   did not make.
8. **Should the map have events of its own?** Four were designed. One is in, as a rule and not as an event: "the guard is
   restless" (a strong host nobody has broken grows from turn 12). Not built: the shepherds' tale (tells one faction where a
   hidden landmark lies), a ledger for sale (pay 15 gold for 10 research, or refuse), and Old Antler (a host that appears when the
   Elk-run is found). The ledger would be the first time the game asks a player a question between turns. My pick: build the
   tale and Old Antler first, and decide on the choice after seeing them.

## 12-23, fourth brief: the merge onto the play branch, deeds, the find's panel, and bigger new lands

### 1. Merged onto the play branch

`claude/ascendant-play-1222` (c11f572: this lane's 74b3eac, the announce lane, the tech tree's two tracks, the shared check) is
merged into this lane. Three conflicts, each resolved by keeping both sides: `rules/province.gd` (loading `grown`, then the
levy's fields), `rules/turn_resolver.gd` `_fight` (a host with no spoils, then the levy diagnosis switch, then the harvest as the
play branch has it), `ui/chronicle/chronicle_model.gd` (the event list). **Whole suite on the merge (bb11056): 2,947 passed, 0
failed, 271 files.** The integration lane has that head.

- **A find is not silent.** The announce lane's rows for this lane's events were already on the play branch and read this lane's
  numbers. Added: a find that pays every turn says so on its finder's panel ("It gives you +3 gold a turn."), and a broken
  host's name carries its article ("You broke the Last Marshal's host"). Others see the minor row only if they saw the find (the
  fog table decides). Picture 14.
- **Deeds.** In a game with Research set to Two tracks, the Old Moot Ground and the Barrowfield pay their owner 1 Fealty, Glory or
  Remembrance a turn in place of their 2 gold, as one more part of the tech tree lane's own deeds line (so the turn report names
  the site). In every other game they pay 2 gold as before. The card says "+1 Glory a turn" to its owner and "+1 of your deed
  currency a turn" while nobody owns it; the Codex entry says it. Tested (`tests/test_landmarks.gd`).
- **Files of other lanes touched, a line or a few each:** `rules/deep_research.gd` (`deeds()` appends
  `NeutralRules.deed_parts`), `ui/herald/herald.gd` (the find's second line), `tools/autoplay/three_way.gd` (a row and a report
  name the new land they were played on).

### 2. The check on the merged tree: Landmarks on against off

Shared check tier, 30 games a map, Standard pace, commanders on (`ASCENDANT_OFFICERS=1`), mending as a new game has it, land win;
code 47c9b02dd29c (bb11056). Reports: `docs/bench-1222/neutrals/check-merged-landmarks-on.txt`, `-off.txt`.

| | Noonfork: Crown / Clans / Candlewake | Highnoon | pooled (60) | median turns, decided | problems |
|---|---|---|---|---|---|
| Landmarks on | 63 / 17 / 20 | 43 / 33 / 23 | 53 / 25 / 22 | 29.5, 20 | 0 |
| off (Varied) | 43 / 23 / 33 | 50 / 23 / 27 | 47 / 23 / 30 | 28, 19.5 | 0 |

- **The Clans: 15 of 60 on, 14 of 60 off.** No change from landmarks. On the merged tree they are at 23-25%, up from 15% on this
  lane's own branch (commanders and the Clans' feeding on a win came with the merge).
- **The hit point ledger fix holds:** 0 problems with landmarks on (it was 1).
- **Followed up in 4 below: it was luck.** The one number to watch was Noonfork with landmarks on, the Crown 19 of 30 (13 with them off), the Candlewake 6 (10). At 30
  games that can be luck and the tool says so for the Candlewake. I have not looked for the cause. If it is real, the first
  suspects are what only the Crown turns to account on Noonfork's landmarks: 3 research a turn on a Noonmark (was 2) and the
  Counting Stones.

### 3. Bigger new lands: small, medium, large

**What it is.** The Map picker's "New land" now comes in six: for two or three players, small (14-16 or 18-21 provinces, the land of
always), medium (24) and large (32 for two; **30 for three**). The same generator makes them, so every seat's part is the same
land mirrored or turned: same terrain, gold, forts and roads. A size is one row of numbers (`MapGen.SHAPES`): provinces a part, how
far apart rival capitals may be, forts a part, the board's size, and how hard it looks for room.

| size | provinces | rival capitals apart | forts a seat besides the capital | board |
|---|---|---|---|---|
| small, two / three | 14-16 / 18-21 | 5-6 | 1 | 1000 x 600 / 790 x 625 |
| medium, two / three | 24 / 24 | 7 / 6-7 | 2 / 1 | 1200 x 720 / 860 x 675 |
| large, two / three | 32 / 30 | 7 or 9 / 6-8 | 3 / 2 | 1340 x 820 / 1070 x 858 |

- **Why 30 and not 32 for three:** every province texture on the 3D map is 32 columns wide (`Vision.WIDTH`), so 33 cannot be
  drawn, and 32 does not divide into three alike parts. 30 is ten a seat. A 31st in the middle (a hub, as Highnoon has) is the
  way to get nearer; not built.
- **A small land is exactly the land it was:** the two pinned lands still make the same provinces (`tests/test_map_gen.gd`), so
  saved games on new lands are untouched. A bigger land's id carries its size after the seats (`wilds2m-41`, `wilds3l-41`); four
  of them are pinned too.
- **Forts by rule:** the first as always (two or three moves out, on the way to a rival); each further fort two moves or more
  from every capital and fort, its own twins across the seam included. **Holders and Noonmarks by rule**, the same rule as on
  every map (`NeutralData.plan`): one Noonmark a seat, guarded by distance.
- **It makes a land every time:** 30 of 30 seeds at each size, under a fifth of a second a land.
- **Bench switch:** `ASCENDANT_MAP=new-m` or `new-l` (every game on its own land, as `new` does for small).

**Fairness** (`tools/balance/land_fairness.gd -- new2m:1 ... new3l:3`, Varied): three seeds a size. Every seat's column is the same
on every land, which is the point of making one part and repeating it.

| map | neutrals | provinces, roads | capitals apart | Noonmarks | per seat: moves to a Noonmark / gold within 2 moves / strength on it / easiest first step / plains-forest-hills within 2, within 4 |
|---|---|---|---|---|---|
| The Far Holm (wilds2m-1) | varied (12 hold, 2 toll, 2 den, 4 town, 2 noonwatch) | 24, 32 | 7 | 2 | 4 / 51 / 14 / 1 / 1-2-4, 2-5-5; 4 / 51 / 14 / 1 / 1-2-4, 2-5-5 |
| The Far Strand (wilds2m-2) | varied (14 hold, 2 toll, 2 den, 2 town, 2 noonwatch) | 24, 32 | 7 | 2 | 4 / 45 / 12 / 2 / 2-2-2, 2-6-5; 4 / 45 / 12 / 2 / 2-2-2, 2-6-5 |
| The High Reach (wilds2m-3) | varied (12 hold, 2 toll, 2 den, 4 town, 2 noonwatch) | 24, 31 | 7 | 2 | 4 / 43 / 11 / 1 / 1-1-4, 1-4-8; 4 / 43 / 11 / 1 / 1-1-4, 1-4-8 |
| The Grey Fells (wilds3m-1) | varied (9 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 24, 30 | 7-7-7 | 3 | 4 / 29 / 8 / 1 / 1-1-2, 1-3-5; 4 / 29 / 8 / 1 / 1-1-2, 1-3-5; 4 / 29 / 8 / 1 / 1-1-2, 1-3-5 |
| The Windward Vale (wilds3m-2) | varied (9 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 24, 30 | 7-7-7 | 3 | 3 / 32 / 8 / 2 / 2-0-2, 2-5-2; 3 / 32 / 8 / 2 / 2-0-2, 2-5-2; 3 / 32 / 8 / 2 / 2-0-2, 2-5-2 |
| The Hollow Holm (wilds3m-3) | varied (9 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 24, 30 | 6-6-6 | 3 | 4 / 32 / 8 / 1 / 2-0-2, 3-3-5; 4 / 32 / 8 / 1 / 2-0-2, 3-3-5; 4 / 32 / 8 / 1 / 2-0-2, 3-3-5 |
| The Lost Marches (wilds2l-1) | varied (18 hold, 2 toll, 2 den, 6 town, 2 noonwatch) | 32, 42 | 9 | 2 | 4 / 48 / 12 / 1 / 1-2-4, 2-6-7; 4 / 48 / 12 / 1 / 1-2-4, 2-6-7 |
| The Broken Downs (wilds2l-2) | varied (18 hold, 2 toll, 2 den, 6 town, 2 noonwatch) | 32, 42 | 9 | 2 | 5 / 52 / 14 / 1 / 2-3-2, 4-5-5; 5 / 52 / 14 / 1 / 2-3-2, 4-5-5 |
| The Lost Strand (wilds2l-3) | varied (18 hold, 2 toll, 2 den, 6 town, 2 noonwatch) | 32, 42 | 7 | 2 | 5 / 53 / 14 / 2 / 2-3-2, 2-7-5; 5 / 53 / 14 / 2 / 2-3-2, 2-7-5 |
| The Lost Marches (wilds3l-1) | varied (15 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 30, 39 | 8-8-8 | 3 | 4 / 33 / 9 / 2 / 2-1-1, 2-5-4; 4 / 33 / 9 / 2 / 2-1-1, 2-5-4; 4 / 33 / 9 / 2 / 2-1-1, 2-5-4 |
| The Far Reach (wilds3l-2) | varied (15 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 30, 39 | 7-7-7 | 3 | 4 / 29 / 8 / 1 / 1-1-2, 2-4-6; 4 / 29 / 8 / 1 / 1-1-2, 2-4-6; 4 / 29 / 8 / 1 / 1-1-2, 2-4-6 |
| The Sundered Strand (wilds3l-3) | varied (15 hold, 3 toll, 3 den, 3 town, 3 noonwatch) | 30, 39 | 8-8-8 | 3 | 4 / 30 / 8 / 2 / 1-2-1, 1-5-4; 4 / 30 / 8 / 2 / 1-2-1, 1-5-4; 4 / 30 / 8 / 2 / 1-2-1, 1-5-4 |

**No seat is sunk** (30 lands a size, each from its own seed, Varied, land win, commanders on, Standard pace):

| | games | finished | median turns | wins by seat | out first, by seat | earliest a seat went out | by faction: Crown / Clans / Candlewake (duels: the first-named's share) | problems |
|---|---|---|---|---|---|---|---|---|
| medium, three (24) | 30 | 30 | 32.5 | 9 / 12 / 7 (2 draws) | 10 / 10 / 8 | turn 10 | 47 / 30 / 17 % | 0 |
| large, three (30) | 30 | 28 (2 at the 60-turn cap) | 38.5 | 7 / 8 / 13 | 11 / 11 / 5 | turn 10 | 20 / 43 / 30 % | 0 |
| medium, two (24) | 60 duels on 30 lands | 59 | 21 to 28 by pair | first seat 31 of 57 decisive | | | Crown-Clans 39%, Crown-Candlewake 60%, Clans-Candlewake 63% | 0 |
| large, two (32) | 60 duels on 30 lands | 59 | 22 to 35 by pair | first seat 25 of 58 decisive | | | Crown-Clans 37%, Crown-Candlewake 60%, Clans-Candlewake 74% | 0 |

- **No seat is sunk.** In games of three every seat wins between 7 and 13 of 30 and goes out first between 5 and 11 times; nobody
  is out before turn 10. In duels the first seat wins 54% on medium lands and 43% on large. The spread between seats (7 against
  13 on large lands for three) is what 30 games give by chance; the lands themselves are the same for every seat.
- **The games are longer, as asked:** a game of three runs a median 32.5 turns on a medium land and 38.5 on a large one (25-27
  on Noonfork), and two of thirty large games were still going at the bench's 60-turn cap.
- **The first Noonmark** falls at a median turn 13 (medium) and 14 (large); by turn 8 in 1 and 2 games of 30.
- **(Superseded by the 60-land row in "For Alex: how the factions line up": this lead did not hold.)** Not mine to fix, but new: on bigger new lands the factions change places. The Clans, lowest on every fixed map, win 43% of
  games of three on large lands and beat both others one on one (61-63% against the Crown, 63-74% against the Candlewake); the
  Crown wins 20% of games of three on large lands. Thirty games a row: a lead, not a finding.
- Reports: `docs/bench-1222/neutrals/new-lands-medium-three.md`, `-large-three.md`, `-medium-duels.md`, `-large-duels.md`.

**After the director's note (12-23, cfb3e92): the Noonmarks moved and the large wheel thinned.**
- On every land made from a seed, each seat's Noonmark now stands in its own part: nearer its own capital than any other, three
  moves out as Noonfork's are (else four, else two), not on a fort, and never beside another Noonmark or beside a province that
  touches one (`NeutralData._own_part`). Fixed maps keep the rule they had. Over 48 lands (8 seeds a size): every land has one a
  seat, all 2 to 4 moves out, two in three or more exactly 3 (`tests/test_map_gen.gd`). The fairness rows above were made before
  this; with it every "moves to a Noonmark" is 3 on the ten lands I printed again.
- The large land for three keeps the inner 30% of its radius empty (`"hollow": 0.3` on its row), so its provinces are spread
  round a middle with no roads across. It still makes a land on 30 of 30 seeds, capitals 7 or 8 apart.
- **Not re-measured:** the 30-land bench rows above were played with the Noonmarks at the seam and the full middle. I did not
  play them again after this change.

**Pictures**

| picture | shows | what is still wrong |
|---|---|---|
| `16_new_land_medium_for_two.jpg` (retaken) | a medium land for two (wilds2m-1), 24 provinces, Varied: each seat's Noonmark in its own far corner (Quillscar, Willowfell), a Noonwatch of 16, three moves from its capital | the seam in the middle now holds only small holds (3 and 6), so the first meeting of the two sides is over cheap land |
| `17_new_land_medium_for_three.jpg` (retaken) | a medium land for three (wilds3m-1), 24 provinces: the three Noonmarks (Wrenfell, Willowscar, Hazeltor) each in their own third, none beside another | plates crowd around Crownkeep; the End turn button's crest touches the coast under Fangridge |
| `18_new_land_large_for_two.jpg` (retaken) | a large land for two (wilds2l-1), 32 provinces, with an inland sea; the Noonmarks at Rushweald and Rookholt, each in its own half's south | at this zoom a plate is small; it is the same camera fit as every map |
| `19_new_land_large_for_three.jpg` (retaken) | a large land for three (wilds3l-1), 30 provinces, its middle left empty; Noonmarks at Marllea, Cinderacre and Thistleacre, one a third | better, not clean: the empty middle is under the fog at the start so it reads as dark land, and a few strength badges still touch a neighbour's plate (the 8 over Otterhold, the 5 by Crowweald) |
| `20_new_game_land_sizes.jpg` | the new game screen on "Large land, three", its picture and its line | six entries for new lands make the Map picker eleven long; the entries are short ("Medium land, two") because the screen has no width to spare at 1280 x 720 |

### 4. The Noonfork number, followed up: 60 more games on and off, the same seeds (31-90)

The check had the Crown at 19 of 30 on Noonfork with landmarks on, 13 with them off. Sixty more games each way on the merged
tree (three_way, land win, commanders on, Standard; the rows now record who broke which host and what each faction's landmarks
pay it at turns 10 and 20; read with `tools/autoplay/landmark_stats.py`). Reports: `docs/bench-1222/neutrals/noonfork-merged-landmarks-*-seeds31-90.md`.

| seeds 31-90 | Crown | Clans | Candlewake | median turns | problems |
|---|---|---|---|---|---|
| Landmarks on | 29 (48%) | 9 (15%) | 21 (35%), 1 draw | 28 | 0 |
| off (Varied) | 30 (50%) | 12 (20%) | 18 (30%) | 30 | 0 |

- **The Crown's 63% was luck.** On the next 60 seeds landmarks do not help the Crown (29 against 30). Over all 90 games it is
  53% on, 48% off. The same seed has the same winner on and off in 29 of 60 games, so landmarks do change who wins, just not toward one side.
- **The Crown does not get the Noonmark first.** With landmarks on a Noonwatch is first broken at a median turn 22 by the Crown
  and turn 22 by the Candlewake (51 and 53 Noonwatches broken in 60 games), turn 24 by the Clans (18). Knights do not break it cheaper or sooner.
- **The Clans are out of the landmark game, and that is the finding.** What a faction's landmarks pay it a turn, on average:

| | turn 10: gold, research | turn 20: gold, research | holds any landmark at turn 20 |
|---|---|---|---|
| Crown | 3.6, 0.8 | 6.4, 2.6 | 54 of 57 games |
| Candlewake | 3.8, 0.9 | 5.4, 1.9 | 51 of 57 |
| Clans | 1.5, 0.8 | 1.2, 0.5 | 20 of 57 |

  The Old Moot Ground, the Clans' own site (it heals their armies), is first taken by the Crown 62 times, the Candlewake 53 and
  the Clans 28 (three stand on Noonfork). Its Den falls at a median turn 4 to the Crown and to the Clans, turn 9 to the Candlewake.
  The Clans take the fewest of every landmark, their own included, and hold less at turn 20 than at turn 10.
- With landmarks off the same shape shows in the Noonmarks alone: held at turn 20 by the Crown in 25 games, the Candlewake 19, the Clans 6.
- **Not fixed, as told.** What I would try first if asked: nothing on the landmarks; this is the Clans not expanding after turn 4, which the provdef and faction lanes already have.

## 12-23, for Alex: how the factions line up on generated lands (one run, no tuning)

Alex asked to "see how the factions line up" on "multiple randomly generated maps". One run on `claude/ascendant-play-1222` at
51d9429 (it has this lane's final generator), in a local worktree, nothing pushed there. Games of three, every game on a land
made from its own seed (seeds 1-60 a size, so 180 different lands), each of the six seat orders ten times a size. As a new game
starts: hired commanders on, Standard pace, Free Holds (the classic neutrals: no Noonmarks, no landmarks), mending as shipped;
win by land on, as in the earlier rows. Rows and reports: `docs/bench-1222/neutrals/lineup-play-51d9429/` (read with
`tools/autoplay/lineup.py`). "Provinces after turn 20" is over the games still going then, a faction already out counting as 0.

### small: 60 games

| faction | wins | share | 95% range | out first | provinces after turn 10 | after turn 20 |
|---|---|---|---|---|---|---|
| Crown | 18 | 30% | 20-43% | 13 | 5.8 | 6.0 |
| Clans | 28 | 47% | 35-59% | 13 | 5.9 | 5.9 |
| Candlewake | 12 | 20% | 12-32% | 13 | 5.4 | 7.0 |

- Wins by seat: 17 / 21 / 20. Draws 0. Unfinished at the cap: 2.
- Median length 24.0 turns (all games; shortest 11, longest 60). Won by land: 51.
- Games that reached turn 10: 60; turn 20: 41.
- Problems: 0 rule violations, 0 errors.

### medium: 60 games

| faction | wins | share | 95% range | out first | provinces after turn 10 | after turn 20 |
|---|---|---|---|---|---|---|
| Crown | 29 | 48% | 36-61% | 10 | 6.5 | 8.5 |
| Clans | 18 | 30% | 20-43% | 19 | 7.7 | 7.8 |
| Candlewake | 11 | 18% | 11-30% | 18 | 6.4 | 6.8 |

- Wins by seat: 21 / 18 / 19. Draws 1. Unfinished at the cap: 1.
- Median length 29.0 turns (all games; shortest 15, longest 60). Won by land: 43.
- Games that reached turn 10: 60; turn 20: 48.
- Problems: 0 rule violations, 0 errors.

### large: 60 games

| faction | wins | share | 95% range | out first | provinces after turn 10 | after turn 20 |
|---|---|---|---|---|---|---|
| Crown | 28 | 47% | 35-59% | 14 | 8.3 | 11.5 |
| Clans | 18 | 30% | 20-43% | 21 | 7.6 | 8.0 |
| Candlewake | 13 | 22% | 13-34% | 19 | 7.5 | 8.3 |

- Wins by seat: 18 / 20 / 21. Draws 0. Unfinished at the cap: 1.
- Median length 27.0 turns (all games; shortest 13, longest 60). Won by land: 44.
- Games that reached turn 10: 60; turn 20: 52.
- Problems: 0 rule violations, 0 errors.

### pooled: 180 games

| faction | wins | share | 95% range | out first | provinces after turn 10 | after turn 20 |
|---|---|---|---|---|---|---|
| Crown | 75 | 42% | 35-49% | 37 | 6.9 | 8.8 |
| Clans | 64 | 36% | 29-43% | 53 | 7.1 | 7.3 |
| Candlewake | 36 | 20% | 15-26% | 50 | 6.4 | 7.4 |

- Wins by seat: 56 / 59 / 60. Draws 1. Unfinished at the cap: 4.
- Median length 27.0 turns (all games; shortest 11, longest 60). Won by land: 138.
- Games that reached turn 10: 180; turn 20: 141.
- Problems: 0 rule violations, 0 errors.

**In the balance ledger** (the pace lane's `balance-ledger/ledger.jsonl`, append-only): seven lines from this lane, each made
at the commit that played its games: the three sizes of this run (play branch 51d9429), the two 30-land Varied rows from before
the Noonmarks moved (3e225ed, marked superseded), and Noonfork seeds 31-90 with Landmarks on and off (ff707fc). The duels are
not in it: `pairs.gd` writes a file the ledger's reader does not take; their reports are in the folder above. The rows kept in
that folder are now the whole rows (per-turn land curve included), with `land_size` and `provinces` on every game.

### Duels on medium lands, 60 a pairing (30 lands a pairing, each played from both seats; seeds 1-30, 31-60, 61-90)

| pairing | decisive | first-named wins | 95% range | median turns | problems |
|---|---|---|---|---|---|
| Crown against Clans | 60 | Crown 23 (38%) | 27-51% | 20 | 0 |
| Crown against Candlewake | 59 (1 draw) | Crown 40 (68%) | 55-78% | 24 | 0 |
| Clans against Candlewake | 59 (1 at the cap) | Clans 36 (61%) | 48-72% | 21 | 0 |

The first seat won 81 of 178 decisive duels (46%).

### What this shows, and what 60 cannot

- **A share of 60 games is good to about 12 points either way.** So a single size's row can tell 20% from 45%, and cannot tell
  30% from 40%. Pooled, 180 games are good to about 7 points.
- **The Candlewake are behind on generated lands, and that is solid:** 20% of 180 games of three (range 15-26%, a fair share
  is 33%), under a third at every size, and they lose both duels (32% to the Crown, 39% to the Clans; both ranges clear of half
  or touching it).
- **The Crown beats the Candlewake one on one (68%, range 55-78%)** and loses to the Clans one on one (38%, range 27-51%: likely,
  not certain; the range reaches past half).
- **Crown against Clans in games of three depends on the size, as far as 60 can say:** on small lands the Clans win 47% and the
  Crown 30%; on medium and large the Crown wins 47-48% and the Clans 30%. Each of those ranges overlaps the other's, so the
  flip between small and bigger lands is a lead, not a finding. Pooled they are 42% and 36%, which 180 games cannot separate.
- **My earlier lead does not hold.** Thirty games on large lands with the Varied neutrals had the Clans at 43% and the Crown at
  20%. Here, with Free Holds and twice the games, large lands are Crown 47%, Clans 30%. Different neutrals and a later commit, so
  the two rows are not the same experiment; but nobody should repeat "the Clans lead on big lands" from the first one.
- **The Clans stop growing; the others do not.** After turn 10 the Clans hold as much land as anyone (7.1 provinces pooled, the
  Crown 6.9, the Candlewake 6.4). After turn 20 they hold 7.3; the Crown 8.8 and the Candlewake 7.4. On large lands it is the
  starkest: Clans 7.6 then 8.0, Crown 8.3 then 11.5. They also go out first most often (53 games of 180; Crown 37).
- **Seats are even:** 56 / 59 / 60 wins over 180 games. The lands are not favouring a chair.
- **Length:** median 24 turns on small, 29 on medium, 27 on large. With Free Holds a bigger land does not make a much longer
  game between computers (138 of 180 end by land); the 38-turn large games of the earlier row were with Varied neutrals, whose
  guarded Noonmarks slow the land race. 4 of 180 were unfinished at the 60-turn cap.
- **No rule problems** in 180 games of three and 180 duels.
- **What this cannot show:** anything about people playing; anything about Varied or Landmarks on these lands (not in this run);
  whether a difference of under about 12 points at one size is real; or why. It is computers at Normal against each other.

## The design as it was sent (12-23; what was built of it is the section above)

Alex: "special landmarks both on the map and then also discoverable through either events, through winning battles, etc. There
should also be varied armies, maybe even unique armies with set randomized army sets that'll always be a challenge that players
will need armies. A lot of this is in the Dominions series... And Age of Wonders as well."

**What I took from each.** From Dominions' magic sites: a site is a small rule-bender tied to a province, most are hidden until
someone looks, each gives one thing (gems there, research and deeds here; a recruit; a thing only that site teaches), and finding
one is news. From Age of Wonders' structures and wonders: the best ones are on the map from turn 1 under a guard you can size up
before you march, the guard is a themed stack and not a random pile, and clearing it pays at once and then every turn. Not taken:
Dominions' dozens of sites a map (one line each has to fit a province card here), and Age of Wonders' roaming stacks.

**One sentence a new player learns:** a landmark is a named place in a province that pays whoever owns the province; some are on
the map under a guard, some are found.

### Landmarks (`data/landmarks.gd`, one row each; "held" is owning the province)

Fields: `id`, `name`, `kind`, `yield` (a turn, for the holder: research, deed, gold), `find` (once, for the first taker), `power`
(the one line), `teaches` (a short list the tech tree lane owns: the holder picks one, a node no research opens), `hidden`,
`found_by`, `guard` (a host below), `speaks_to` (a faction that gets more from it). Yields are the tech tree lane's: a lore site
pays 3 research a turn, a deed site 1 of the holder's deed currency (Fealty, Glory, Remembrance).

| landmark | on the map? | what it gives its holder | guard |
|---|---|---|---|
| **Noonmark** (the Sun-Nail, the Pouring, the Upward Stair; built) | visible | 3 research and 4 gold a turn | Noonwatch |
| **The Halfway Mountain** (High Noonmark; built) | visible | 3 research, 8 gold, and one pick from its teaching list | the Last Marshal's host (unique) |
| **The Counting Stones** (standing stones; the art exists) | visible | 3 research a turn | Stonewardens |
| **The Drowned Archive** | visible | no yield: the first faction to hold it picks one of three workings (Found Lore); a later holder picks from what is left | the Archive's Keepers |
| **Moot Hall of the Hearth League** | visible | 1 deed a turn | Hearth League Muster |
| **The Long Eye** (a watchtower; the art exists) | visible | you see every province within two moves of it, fog or not | a Toll Company |
| **The Old Mill** (the art exists) | visible | 6 gold a turn; an army that ends a quiet turn there heals as in your capital | a Free Company |
| **The Barrowfield** (speaks to the Candlewake) | visible | 1 deed a turn; for the Candlewake also: 2 dead lie there every turn to be raised | the Barrow Watch |
| **The Old Moot Ground** (speaks to the Clans) | visible | 1 deed a turn; for the Clans also: Elkhorns can be recruited there | a Wildkin Den |
| **The Reliquary** (speaks to the Crown) | visible | 1 deed a turn; for the Crown also: the province counts as a fort for recruiting | Hearth League Muster |
| **A hold's ledger** | hidden: found by beating a record-keeping Free Hold | 10 research, once | (the hold itself) |
| **A buried noonstone** | hidden: found by owning the province 4 turn ends running | 1 research a turn from then on | none |
| **The Elk-run** | hidden: found by winning any battle in that forest | Elkhorns can be recruited there (2 a turn) | Old Antler (unique), who comes out when it is found |
| **A sealed stair** | hidden: found by a ruler or commander spending a turn searching the province (a new order) | one pick from a teaching list | none; the search costs the turn |

A map has few: the Twin Isle 2 visible and 2 hidden, Noonfork 3 and 3, Highnoon 7 and 4. Hidden ones are dealt from the game's
seed among provinces that fit, alike for every seat.

### Guardian hosts (`data/hosts.gd`): a named set piece, a fixed core, the rest dealt by seed

Fields: `id`, `name`, `tier`, `core` (always there), `slots` and `pool` (that many more, drawn by the game's seed, so two games'
Noonwatches differ but both are Noonwatches), `captain`, `mend` (the share that comes back each turn: 0, a half, all), `spoils`
(whether beating it relights a flame and feeds Harvest), `reward` (once, to whoever breaks it).

| host | tier | core + dealt | mends | spoils | notes |
|---|---|---|---|---|---|
| Free Company / Hillguard / Wildkin | 1-2 | today's 3-5 | no | **no** | a sure win feeds nobody |
| Toll Company | 1-2 | 2 Tollmen + 1-2 of {Tollmen, Slingers} | no | no | taxes its neighbours; its strongbox (12 gold) to whoever beats it |
| Wildkin Den | 2 | 2 Wildkin, 1 Elkhorns + 2-3 of {Wildkin, Elkhorns, Slingers} | its living, fully | no | |
| Hearth League Muster | 3 | 3 Town Watch, a captain + 4 of {Town Watch, Free Spears, Slingers} | 1 fallen a turn | yes | |
| Stonewardens, the Archive's Keepers, the Barrow Watch | 3 | a themed core of 3 + 4 from the host's own pool of five | a half | yes | three hosts, one shape |
| Noonwatch | 4 | 6 Noonwardens, a captain + 7 of {Noonwardens, Town Watch, Elkhorns, Slingers} | **a half** (today: all) | yes | see below |
| **The Last Marshal's host** (unique, the Halfway Mountain) | 4+ | the Marshal (a commander with Inspire), 8 Noonwardens + 9 dealt | a half | yes | one a map |
| **Old Antler** (unique, the Elk-run) | 3 | Old Antler (a great elk: one very strong fighter), 4 Elkhorns | its living, fully | yes | appears when the Elk-run is found |

- **Scaled so a start cannot take one:** tier 3 needs the start army and about 60-100 gold more in one army, tier 4 about 230,
  the Marshal about 300 (measured by `tools/balance/neutral_odds.gd`, as today). A guard also grows one fighter for each move it
  stands closer than 3 to the nearest capital, which is the fix for prizes falling by turn 8 on generated lands.
- **Mending by half is the change Alex asked for:** a strong guard can be worn down over two attacks made within two turns, and
  is whole again if you wait. The Noonwatch moves from "all" to "a half" as a number on the host.
- **Spoils per host** is the provdef lane's finding made data: small sure wins feed nobody's flame or Harvest; hard fights do.
- **All hosts stay put.** One roaming kind (a host that leaves a broken landmark to retake it) is possible later, behind its own switch.
- New fighters wear the Free Holds' figures until their art is judged. On the map: today's pips, and a small icon of the landmark.

### Discovery

Four ways, all data on the landmark (`found_by`): winning a battle in the province; owning it N turn ends running; a ruler or
commander searching it for a turn (a new order: the army stands still and does nothing else; a province says "searched, nothing
here" afterwards, so nobody searches twice); an event. A discovery is the public event `landmark_found` (province, faction,
landmark, how), with its own announcement panel and picture (one row in the announce lane's table). Under fog a rival is told
only if it sees the province; the landmark then shows on its map too.

### Events (`data/map_events.gd`): four rows to start, built to grow

Each row: when it can fire (turn window, who qualifies), its text, a choice where one earns it, and what it does.
1. **Shepherds' tale** (turns 4-10, a faction that owns a hills province): "they speak of stones that count the days." Reveals
   where one hidden landmark is (not what it is) to that faction alone.
2. **A ledger for sale** (turns 6-14, a faction next to a Free Hold): pay 15 gold for 10 research now, or refuse.
3. **The guard is restless** (turn 12 on, a visible landmark nobody has taken): its host gains two fighters; everyone is told.
   This is the clock on a wall nobody attacks.
4. **Old Antler stirs** (when the Elk-run's forest first changes hands): the Elk-run is revealed to everyone and Old Antler stands there.

Events are rolled from the game's seed in the turn's own resolution, so a replay has the same events.

### Placement (the rule `NeutralData.plan` already follows, extended)

The contested middle is richer than home ground: teaching and lore sites go to the provinces most evenly far from two capitals,
faction and deed sites one step nearer a home, gold and sight sites near home. Every seat reaches the same kinds at the same
distances (a kind goes to a province and its twins), and `tools/balance/land_fairness.gd` prints it. The seed gives the same map.

### Art (Ludo, cap 300, nothing in the game unjudged)

One Review Table batch: 10 landmark pictures for the map and the announcement panel (three already have world art: the stones,
the mill, the watchtower), and portraits for the two unique guardians and three new host fighters. Placeholders meanwhile: the
gilt sun for every landmark, the Free Holds' figures for every fighter.

### Build order, each step behind a "Landmarks" setting beside Neutrals, off by default

1. Hosts as data (core + dealt slots, mend share, spoils, strongbox), the Noonwatch on a half; the guard scaled by distance.
2. `data/landmarks.gd` with the visible ones, their yields and powers; the Noonmark becomes the first row.
3. Hidden landmarks and the three plain ways to find them; `landmark_found`.
4. The search order, the teaching pick (with the tech tree lane's lists), the four events.
5. The art batch.
