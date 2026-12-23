# Cloud run 2026-12-22: the research trees (lane TECHTREE)

Branch `claude/ascendant-techtree-1222`, from `claude/ascendant-pace-1222` d6ad72c.

The ask: more technologies for each faction, thought through. A player should pick a path through the tree that gives an identity,
and research about half of it at most in an ordinary game.

## HANDOFF (kept current)

- **Phase 1, the design: written.** `docs/design-notes/tech-trees-1222.md`. Its node tables and the three pictures are printed from
  one table, `tools/design/techtree_1222.py` (`tables`, `svg OUTDIR`, `json`); `tools/design/techtree_1222_png.js OUTDIR` turns the
  SVGs into PNGs. Change a node there, print again, paste the tables over the end of the note.
- **Pictures:** `docs/cloud-run-1222-techtree-shots/tree_crown.png`, `tree_clans.png`, `tree_candlewake.png` (diagrams of the
  proposal, not screens of the game).
- **Baseline measured:** 120 games of three at Standard on d6ad72c, rows and `report.md` in `docs/bench-1222/techtree/base/`.
  `tools/autoplay/research_trace.gd` plays and writes a line a game (every node with its turn, research gained, battles);
  `tools/autoplay/research_report.py LABEL files...` makes the tables. Four processes of 30 games take about 35 minutes.
- **Phase 2, the build behind "Research: Deep":** see "The build" below (kept current as it lands).
- **Where it stands (12-23, last):** head merged onto `claude/ascendant-play-1222` ab5dbedd; both pickers default to Short. Two
  tracks has its column on the research panel and a like-for-like row beside the Short baseline (the last section before
  "Bench"). Waiting for Alex, not built: Master Works, deed-opened steps, the landmark node, the sidebar merge with the
  announce lane. Not done here: the whole suite on the merged tree (last whole run was before the merge: 2,749 passed, 4
  failed, all four since fixed and their files passing), and deed counts in `pace_trace.gd`.
- **Asked and not yet answered when the design was written:** the caster lane's design page, the maps lane's prize provinces, the
  harvest lane's healing and upkeep hooks. The note's "Hooks" section says what was assumed; it changes first if they differ.

## For Alex

The choices are at the top of the design note (eleven, each with my pick and its undo). The three that matter most:

1. Four roads a faction and one Oath sworn, or three roads.
2. Spells come with the road, and the Magic tab stops being a shop.
3. Land pays half the research it did; the rest comes from lore sites, each faction's own source, and a ruler who holds court.

## The baseline, in four lines

- A winner ends holding 81-100% of today's tree, an ordinary seat 75-81%. Nobody has a path.
- Every faction has a node all 120 seats take (Drillyard, Boar Hide, Thicker Tallow), and 2 to 6 distinct first-four orders.
- The two Oaths are a coin toss in every faction (55/45, 50/50, 54/46).
- A winner makes 438 research in 40 turns; the tree costs 285.

## The build

**The switch.** New game screen, on the seed's row beside the pace: "Research: Short" (today's tree) or "Research: Deep". Short unless
picked, so tonight's game is untouched. A game carries its own flag (`GameState.deep_research`, saved only when true); every older
save, replay and fixture plays today's tree. From the command line: `-- --deep-research`. For the bench:
`ASCENDANT_RESEARCH=deep`, or `research_trace.gd -- --deep`.

**One faction at a time.** A faction with a row in `DeepPathData.TREES` researches its deep tree in a deep game; a faction
without one plays today's path and Magic tab in the same game. Built: **all three**, the Aurel Crown first, then the Thornmane Clans, then the Candlewake (each its own commit).

**How it sits beside today's tree.** A deep node has its own id (`d_crown_...`) and may *grant* nodes of today's tree: the deep
Oath of the Dawn grants today's `crown_oath_dawn`, Dawn Chapels grants `sunlance`, Celestial Host grants `crown_celestial_host`.
A granted node is recorded as researched at no price, so every rule, text, picture and announcement of today's node works as it
does. On a deep tree today's nodes cannot be bought ("Sunlance comes with Dawn Chapels (the Dawn Road) in this game").

**Where things are.**
- Numbers and every node: `data/deep_paths.gd` (prices by pace, the economy, the Crown's 28 rows).
- Rules: `rules/deep_research.gd` (node states, the Oath's lock, prices and Breadth, effects, the economy's parts, mending).
- Hooks: `AscensionRules` (node_data, price, nodes_for, node_state, research_rate, research_step, apply_node),
  `TurnResolver._research_phase` (the granted nodes' events; `_deep_mending`), `RulerRules` (has_mandate, price_mods, the kept
  power check), `SiegeRules` (recruit_limit_for, capture_wait, fortify_cost, the commander's fort level), `DefenseRules` (the
  level a levy grows to, the level captured land starts at), `FogRules.sight_sources`.
- The computer: `AIPaths.choose_road`, `deep_sequence`, `deep_order_for`; `AIPlayer._plan_research`.
- Screens: `ResearchPanel._deep_tree` and `_deep_card`, `PathView.deep_rows`, the new game screen's `research_picker`.
- Codex: "Research: Deep" and a page a road (`road_crown_dawn` ...).
- Tests: `tests/test_deep_research.gd` (24).
- Pictures of the panel: `tools/shots/deep_research_shots.gd` makes `panel_1_unsworn.jpg` and `panel_2_iron_crown.jpg` (staged
  states, the panel alone). What is still wrong in them: a card's short line is cut where it is long ("Sunspears, Seraph");
  the cards have no art yet; the Magic tab is still there and its eight cards all read "comes with ..." (it should become
  the spellbook only); the big text block on the right is the old sidebar's.

**The Crown as built, where it differs from the design note's first draft.** The note's tables are updated to the built rows
except where a row waits on another lane (marked there).

| node | built tonight | waits for |
|---|---|---|
| Quartermasters | every fort takes 1 more recruit | upkeep (harvest lane): "troops in forts cost no upkeep" |
| Captains' Commissions | a Knight Captain costs 10 less and can be hired at a palisade | commanders lane: "three before the price rises", the Banneret |
| Lords Lieutenant | commanders cost half; keeps and citadels take 2 more recruits | commanders lane: "never dearer", +2 army size |
| Beacon Towers | your land sees two provinces out | (forts already saw two; the warning a turn ahead is not built) |
| Watch Rolls | forts earn 3 gold; the Watch grows to 3 | the levy's cap and price are not changed (38 places read them) |
| Siege Foundry | rams cost 8 | "a ram for every 3 troops" (siege damage is computed in 18 places without a faction) |
| March Wardens | a palisade costs 10 | "built in one turn" (the build time is read from the level in the same way) |
| The Ring of Keeps | a palisade recruits as a keep, a keep as a citadel | building citadels, +3 walls |
| The King's Own (was the Royal Ordnance) | Drilled Ranks' rule by research | double siege damage |
| The Great Charter | the ruler gains 3 kept power | (was "a free mandate": kept power says it in the game's own coin) |

**The Clans as built, where they differ from the design note.** The note keeps the design; these rows are what plays tonight.

| node | built tonight | the design's, not built |
|---|---|---|
| Trophies (their own source) | 1 research for every enemy unit lost in a battle won against a rival, at most 5 a battle; 10 for a rival's fort. Nothing from Free Holds or levies | as designed |
| Lick Wounds | an army that won a battle this turn heals a fifth at the end of the turn | as designed |
| Living off the Land | every fort takes 1 more recruit | upkeep (harvest lane): no upkeep abroad |
| Many Chiefs | a Warchief costs 10 less, hired at a palisade | commanders lane |
| Crows and Runners | armies see two provinces out | "the size of every army next to your land" |
| Blood Levy | the Blood Road's Opening, as designed | |
| Oath of Blood | Red Tithe is Red Harvest's rule: 1 gold for every enemy fighter lost (the design said 2) | |
| Trophy Poles | Trophies double | as designed |
| Oath of the Raid | captures pay three times income, once | "every time you take it, and 20 for a fort" |
| The Great Raid | Feast of Victory's rule: winners heal to full | the strike two provinces deep (road moves are read in six places with their rings and forecasts) |
| Horn of the Hundred Clans | Muster Grounds' rule: every recruit a fifth cheaper | a warband joins at every fort taken |
| War Lodges | a palisade costs 10 and takes 1 more recruit | recruits with no fort |
| The Gathering | War Bears cost 6 less | a hired commander brings two Tuskers |
| Oath of the Moot | the capital earns 1 for every province | as designed |
| The High Moot | Iron Discipline's rule | every commander recruits where it stands |
| The Hundred Banners | commanders cost half; keeps and citadels take 2 more recruits | commanders lane |

**The Candlewake as built, where they differ from the design note.**

| node | built tonight | the design's, not built |
|---|---|---|
| the Dead Remember (their own source) | 1 research for every province of theirs in Deep Wake (the capital starts there) | as designed |
| Re-pouring | wounded heal a fifth a turn in a harbour | as designed |
| Corpse-Candles | every fort takes 1 more recruit | upkeep (harvest lane): the risen cost none |
| Pallbearers | a Lamplighter costs 10 less, hired at a palisade | commanders lane |
| Window-Lights | your land sees two provinces out | "sees out of the Wake" only |
| Lych-Ways | the dead rise every 3 turns where they rise | as designed |
| Grave-Gleaning | every Harvest raises one more (the Swelling's rule) | "a Lamplighter's army raises one after a win over a rival's four or more" |
| Oath of the Procession | Tallow Levy's rule: Wickwardens cost 5 | Death-Duty: one rises when land reaches the Wake-Line |
| The Long Procession | candlebeasts poured on the Wake-Line | as designed |
| Nothing Wasted | Kindling's rule: new armies start at flame 2 | half a destroyed army rises at the capital |
| Lamp-Posts | captured land is a harbour for 2 turns (games with forts) | as designed |
| Wick-Trimmers | an army led by a commander keeps its flame on an idle turn | "never below flame 1" |
| Oath of the Lamp | King's Roads' rule: two provinces through your own land | harbour to harbour |
| The Beacon Chain | land next to a fort of yours is a harbour | as designed |
| The Noon That Never Ended | all your land is a harbour | as designed |

A caution kept in view: the benches say the Candlewake gain from anything that makes a win cheap or a flame safe. Grave-Gleaning
as built is the Swelling's rule without its conditions, and Wick-Trimmers as built is stronger than designed. Both are the
first numbers to cut if the Candlewake run over 42%.

Four Clans nodes, three Candlewake nodes and two Crown nodes give a mandate's rule by research (free to a ruler who already holds the mandate). That was
the quick way to give a node a real verb tonight; it is also a design question (For Alex 8 in the note).

**Known gaps in the build.**
- Under fog a rival is told of an Oath only where it is one of today's (the Dawn, the Forge, the Grove). The Oaths of the Writ,
  the March, Blood, the Raid and the Moot are in your own report and on your own panel, not yet in a rival's.
- A Clans ruler who holds Red Harvest's rule by the Oath of Blood can still buy Red Harvest by sacrifice after Blood Pact, for nothing.
- The research queue works with deep nodes, but its "Then" list was not looked at with 19 nodes in it.

**The research economy as built** (Crown): capital 5, 1 for every two other provinces, Scriptoria (1 for each keep and citadel),
2 while the ruler ends the turn in the capital. Not built: lore sites and finds (they need the maps lane's provinces), a caster
studying (the caster lane).

**The computer.** It draws a road from its build and the land round its capital (weights 1 to 7, every road possible), walks
Opening, a Work, the Oath, the Becoming, then the mending node, the second Work, the rest of the Common Lore, the Height, and
then the Openings and Works of the other roads, its pair first. Not built: the two interrupts (mending when wounded, watch when
raided) and the rival's road as a weight.

### Suite

Full run on the first Crown commit (6223662), 4.5.1, one process a file: **2,739 passed, 4 failed, 248 of 248 files, 0 script
errors.** The four were two files: `test_screens_fit` (the new picker made the new game screen's seed row 25 pixels too wide at
1280x720: the picker is now "Research: Short / Deep" in a smaller face, and the file passes, 18 of 18) and `test_faction_audit`
(the new data file and Codex pages needed their marks: added, 4 of 4). 

Full run at bb89a2d (all three deep trees, two tracks, the pace lane's final Standard merged in): **2,749 passed, 4 failed, 248 of
248 files, 0 script errors.** The four, in three files, all from this lane and all fixed after it: `test_screens_fit` (the
picker's third item, "Research: Two tracks", widened the new game screen's row: the button is now as wide as its pick),
`test_chronicle_model` (the two new events, "trophies" and "deeds", needed Chronicle templates) and `test_codex_factions` (the
shared pages named the Candlewake: each faction's deeds and sources now have a page of their own). Those files and every file
this lane touches pass at the head (113 tests in 7 files); the whole suite was not run a third time.

### Two tracks (12-23): built, and its first bench

After the single-currency bench the design changed (the note's "Two tracks?"): the Oath, Becoming and Height are paid in a deed
currency, research buys the rest. Built for all three factions as the picker's third value, **Research: Two tracks**
(`GameState.oath_track`, which also turns on the deep trees; `-- --oath-track`; bench `ASCENDANT_RESEARCH=tracks`). The
single-currency build stays selectable as "Research: Deep".

- **Data:** `DeepPathData.OATH_TRACK`, a row a faction: the name, prices by pace, the deeds and what each pays, the floor, "double
  while behind", and the mode. Fealty is banked; Glory cannot be held above the next step's price; Remembrance is a tide that is
  never spent (what its deeds left, plus the Wake as it stands).
- **Rules:** `DeepResearch.deeds`, `oath_step`, `level`, `mark`, `trim_hoard`, `track_line`; `Faction.renown` and `oath_target`
  (saved only when set; hidden from rivals). An Oath-track step is its own target beside research (a research order naming one
  sets it); on two tracks an Oath needs only its road's Opening. The factions' own research sources pay nothing there.
- **Screens:** the top bar's research chip gains one line ("Fealty 14 · Living Iron at 14"); the panel's identity line carries
  it and Oath-track cards are priced in the currency. Not built: a second column on the panel, the Master Works, the deed-opened
  steps, the landmark node (all in the design note).
- **Measured first:** `tools/autoplay/deed_trace.gd` recorded the raw deeds of 120 games of today's tree (Noonfork), and
  `deed_report.py` and `deed_variants.py` priced them. My estimated timings were wrong in every faction (the Clans' burn fired on
  20 of 25 turns; the Candlewake's tide was far too generous). The prices and guards built are the ones the recorded games
  support: `docs/bench-1222/techtree/deeds/`.

| Noonfork, Standard, games of three | Crown / Clans / Candlewake wins | Oath / Becoming (median turn; share reaching the Becoming) | a turn-12 leader's head start on its Becoming | battles a game against rivals |
|---|---|---|---|---|
| today's tree (`base/`, the old Standard) | 38.3 / 20.0 / 39.2 | 8 / 11, 8 / 12, 7 / 10 (97-99%) | 1.5 turns | 6.6 / 5.8 / 6.6 |
| deep, single currency (`deep-crown-clans/`) | 42.5 / 15.8 / 36.7 | Crown 11 / 16 (95%), Clans 12 / 17 (78%) | 3.5 | 6.0 / 4.8 / 6.0 |
| **two tracks, first prices** (`tracks/`, 120 games, 63c7bf1) | **39.2 / 19.2 / 40.8** | Crown 10 / 12 (95%), Clans 9 / 14 (78%), Candlewake 9 / 11 (97%) | 3.1 | 5.0 / 4.2 / 5.7 |
| two tracks, retuned (12 games, seeds 1-12, a smoke run: timings only) | too few to say | Crown 6 / 12 (100%), Clans 5 / 12 (91%), Candlewake 5 / 10 (100%) | | |

- **Two tracks undoes most of the lean:** the Crown is back at 39%, the Clans at 19% (their baseline on this build of Standard
  was 20%; the pace lane's final Standard has them at 24%). The Becoming is back near today's turn for the Crown and the Candlewake.
- **The Clans' Becoming was still late** (turn 14, 78% of seats) in that run. Since then: tempo dropped as a deed, steps 6 / 10 / 30,
  and an Oath needs only its Opening. The smoke run has them at 5 / 12 with 91% reaching it. Not benched at size: the director's
  rule is no 120-game bench a tweak.
- **Battles are down** in every deep row (the Clans 4.2 against rivals, 5.8 before). Not explained yet. It is the number to
  watch, because no tree may make the computer quieter.
- **All four roads are taken** by every faction; no violations in 120 games.
- Everything here is one map. On the 28-province map the pace lane sees winners finish today's tree by turn 24, so both price
  tables need a per-land answer; Long's rows are the stand-in.

### Since the two-track bench (12-23, later)

- **The shared balance check** (`tools/balance/check.py`, the pace lane's, merged in). CHECK tier, two tracks retuned
  (`--rules "ASCENDANT_RESEARCH=tracks"`), **Noonfork only**, 30 games, so plus or minus 17: Crown 30%, Clans 23%, Candlewake
  47%; median 24.5 turns, 0 at the cap, 6.5 rival battles a game, 0 problems. Nothing there differs from today's game beyond luck.
- **"Battles fell" is withdrawn.** My tracer counted them per seat; the shared tool's count for two tracks is 6.5 a game, no lower
  than today's. Until one tool measures both rows it is not a finding.
- **Prices scale with the land.** Deep and Oath-track prices are for 18 provinces; on a bigger land every one is multiplied by
  provinces / 18 (`DeepResearch.land_price`; half again on 27), said in the picker's hover and the Codex. Built because the pace
  lane sees 89% of winners finish today's tree by turn 24 on the 28-province map.
- **Why the Crown wins the bigger map** (arithmetic on the pace lane's cached rows, sent to the director and the harvest lane):
  it earns about 11 gold a province from the first ten turns on both maps, the Clans 7.4, the Candlewake 6.4. Its path's
  per-province gold is only about a sixth of that, so capping or tapering Market Charters and the tithe would move its peak income
  2-4 gold in 100. The measured lever is per-province income for the Clans (the pace lane's Heavy Tithes run on the 28-province
  map: Clans 15% to 32%, Crown 53% to 42%, of 60 games).
- **Corrected by the pace lane's measured income parts** (its 473dfd1): at turn 10 the path pays the Crown 10.2 gold against
  the Clans' 3.2, a third of the Crown's lead of 22, and more by turn 20 (15.7 against 5.4); Heavy Tithes in two Crown builds is
  most of the rest. My "a sixth" above was an estimate and holds only at turn 5. So the taper is not cosmetic, and it is built:
  on a deep tree Market Charters, Deep Mines and the King's Peace pay in full in the first four provinces they count and half
  after, and Tithe of Light counts the first six provinces in full and the rest as half (`DeepPathData.TAPER`, the Crown only;
  today's tree is untouched). Not measured: the 28-province map is not in this branch yet.
- **To do when the harvest lane's branch meets this one** (its final numbers, 339e24e): resting mends 10% a turn in an own fort
  and 10% every second turn on own open land; the Clans already mend 10% at once after a won battle (The Pack Feeds). So the
  Clans' Lick Wounds must not bring "mend after a win" a second time: it becomes "The Pack Feeds mends a fifth" (it raises
  `MendData.PACK_PCT` for them). The Crown's and the Candlewake's mending nodes hook `MendRules.rest`; the supply nodes hook
  `UpkeepRules.allowance`. Until then the three carry the stand-in rules listed above.
- **Casters, settled by the owner** (the commanders lane): the skill is "mastery" (0-3), as this tree already calls it, and
  research raises it and unlocks spells, never the number of casters. The Candlewake's caster commander is the Vigil-Keeper,
  whose signature spell Bank the Flame holds one army's flame from falling. That overlaps the Lamp Road's Wick-Trimmers as built
  ("an army led by a commander keeps its flame on an idle turn"): when the casters are merged, Wick-Trimmers should become the
  step that teaches or strengthens Bank the Flame, not a second way to the same thing.
- **A rule of thumb for every later node:** gold per province held is a snowball on a big map; a flat sum or gold per fort is not.
- **Landmarks agreed with the neutrals lane:** a lore site pays 3 research a turn, a deed site 1 of the deed currency
  (`Faction.renown`, paid only in a two-track game), a record-keeping Free Hold a find of 10; three teaching sites with three
  picks each are reserved by id and do nothing yet.

### The Oath track on the panel, the same-tool baseline, the Candlewake on big maps (12-23, last)

- **The panel's second column** (28e95d4b). In a two-track game the research panel's right column carries the Oath track under
  what is being researched: "Fealty: 6 held" (for the Candlewake "Remembrance stands at 7", since a tide is never spent), the
  three steps on a line each with their price ("Oath of the Forge · 6 of 10" with a bar for the one chosen, "Living Iron · 14",
  "The Iron Law · 30"; before a road is chosen the bare steps, "Oath · 10"), and the deed that would pay next, picked from the
  land as it stands ("Hold Ashford 2 more turns: +2 Fealty", "Raise a palisade: +3 Fealty", "Win a battle against a rival: +3
  Glory", "Bring Greywater to the Wake-Line: +1 Remembrance"; doubled while a rival holds more land). How the currency is
  earned in full is on hover and in the Codex (`deeds_<faction>`). `DeepResearch.oath_column` and `next_deed` are the pure
  part; `ResearchPanel._oath_column` draws it. Pictures, looked at, at 1280x720: `docs/cloud-run-1222-techtree-shots/`
  `panel_3_tracks_crown.jpg`, `panel_3_tracks_clans.jpg`, `panel_3_tracks_candlewake.jpg`. I first drew it as a strip under the
  tree; it read as a footnote, so it moved beside the research it sits next to in the player's head.
  *Undo:* delete the three lines in `_fill_sidebar` that call `_oath_column`.
- **The same-tool baseline, side by side.** Both rows are `tools/balance/check.py check`, 30 games a map, the same seeds,
  Standard, hired commanders on (`ASCENDANT_OFFICERS=1`), resting and mending on, levies and upkeep off. The Short row is the
  pace lane's, on `claude/ascendant-play-1222` at ab5dbedd (its `docs/bench-1222/pace/play-branch-check/`, taken, not replayed).
  The two-track row is this branch at 28e95d4b, which is ab5dbedd plus this lane (`--rules "ASCENDANT_RESEARCH=tracks
  ASCENDANT_OFFICERS=1"`, rows in `balance-cache/d1361eaae9a9/`). A share of 30 is plus or minus 17, of 60 plus or minus 12.

  | | research | Crown / Clans / Candlewake | median; decided | rival battles; quiet late turns | at the cap; problems |
  |---|---|---|---|---|---|
  | Noonfork, 30 | Short | 37% / 37% / 23% | 27; 18 | 8; 50% | 0; 0 |
  | Noonfork, 30 | Two tracks | 27% / 33% / 37% | 24.5; 12 | 5; 56% | 1; 0 |
  | Highnoon, 30 | Short | 40% / 37% / 23% | 32; 23 | 13; 36% | 1 of the 60; 0 |
  | Highnoon, 30 | Two tracks | 37% / 30% / 33% | 32.5; 22 | 10; 41% | 0; 0 |
  | **pooled, 60** | Short | **38% / 37% / 23%** | 30.5; 20 | 10; 43% | 1; 0 |
  | **pooled, 60** | Two tracks | **32% / 32% / 35%** | 29; 18 | 9; 48% | 1; 0 |

  What it says, and no more: **two tracks does not break the game Alex plays tomorrow.** All three factions are between 27%
  and 37% on both maps, games are the same length, nothing errors. The Candlewake read 35% of 60 against 23% of 60, which is
  the one gap near the edge of luck (the ranges are 23-47 and 14-35); it is a thing to look for in a FULL run, not a finding.
  What to watch: on Noonfork two-track games are decided earlier (turn 12 against 18) with fewer fights between rivals (5 a
  game against 8) and more quiet late turns. Thirty games cannot say whether that is the tree or the draw.
- **My earlier two-track rows had hired commanders off** (the 33/20/47 and 40/20/37 above, at e7d14ea9): the Clans' 20% there
  was the game without commanders, which the pace lane found mended by them. Those rows stand as measured and are not the ones
  to set beside the Short baseline. The first try at this row stalled for 20 minutes on a stale class cache in my bench
  worktree and played nothing; a worktree moved to a new head needs `godot --headless --import` before a bench.
- **Does Glory reach the Becoming late?** (The director's question, read after the column was built; answered from the
  like-for-like row above, two tracks with hired commanders on.) Median turn of the Becoming, of the games where the seat took
  one that the tracer can see: **Clans 14.5, Crown 14, Candlewake 12** pooled; Noonfork 10.5 / 12 / 9, Highnoon 16 / 15.5 / 13.
  The Oath: Clans 5.5, Crown 7.5, Candlewake 6. The Clans are at most 3 turns behind the Candlewake and level with the Crown,
  under the four-turn line set for a retune, so no price was changed and no further check was run. The Clans' 20% that
  prompted the question was the row without hired commanders; with them on they are at 32%. Caveat: `pace_trace.gd` sees an
  Oath or Becoming only on roads that grant one of today's (it reads today's flags), so these medians are of 20-50% of seats;
  deed counts and deep steps in that tracer are still to do.
- **`round()` to `PortableMath.round_i`** in `DeepResearch.land_price` and `land_words`, as the integration lane did on the play
  branch (89dbd9ec), so the next merge does not conflict.
- **The Candlewake on big maps, one line, design only:** nothing in either tree helps them where the land is wide, because
  their Wake grows a province at a time while a rival's income grows by the province. Best candidate: Remembrance for breadth
  of the dead, 1 for every province of theirs where the dead have risen at least once (counted as the land stands, like the
  Wake-Line's 1, so it grows with the map and is lost with the province), so a wide Candlewake reaches its Becoming on the same
  turn as a tall one. Second candidate: the Wake's upkeep free in provinces beyond the sixth. Neither is built or measured.

### Bench (single currency)

Games of three, Noonfork, Standard, Normal in every seat. Rows and reports: `docs/bench-1222/techtree/`.

| | Crown / Clans / Candlewake wins | median length; over 40; at the cap | a winner's share of its tree; nodes bought | roads taken | battles a game against rivals |
|---|---|---|---|---|---|
| today's tree (`base/`, d6ad72c, the old Standard) | 38.3 / 20.0 / 39.2 | 27; 20; 3 | 81-100%; 11-13 of 14 | two sides, a coin toss | 6.6 / 5.8 / 6.6 |
| today's tree, the pace lane's final Standard (its own bench, a6e363c) | 36.7 / 24.2 / 36.7 | 25 | | | |
| the Crown alone on a deep tree (`deep-crown/`, 60 games, 5f8bac2; 18 of them replayed, see below) | 43.3 / 21.7 / 31.7 | 25; 5; 2 | Crown 21%; 8 of 28 | writ 23, dawn 14, march 12, forge 11 | 5.1 |
| **the Crown and the Clans on deep trees** (`deep-crown-clans/`, 120 games, 5f8bac2) | **42.5 / 15.8 / 36.7** | 25; 15; 6 | Crown 22%, 9 of 28; a Clans seat 17%, 6 | Crown: writ 42, forge 31, dawn 24, march 22. Clans: moot 34, raid 32, blood 32, grove 20 | 6.0 / 4.8 / 6.0 |

- **The budget holds:** a winner buys about a fifth of the tree by price on today's map; all four roads are taken by both factions.
- **The Clans sink to 15.8%.** It is the lean every dearer path showed tonight: the Becoming lands around turn 17-20 and the
  Clans cannot wait for it. Moving Blood Levy to a first step and paying them research for kills did not hold them. This is the
  measured reason the Oath track moves off research (the design note's "Two tracks?").
- **Roads are not even:** the Forge Road wins 22 of its 31 games, the Marches 5 of 22, the Grove 1 of 20.
- **The Clans fight one battle fewer a game.** Wrong direction; watch it in every later row.
- No violations in 162 deep games.
- **A mistake of mine:** I reverted the Crown-alone files to a partial commit while tidying, and 18 of its 60 finished games were
  lost. They were replayed on the same seeds (`fill_*.jsonl` beside the first files) and the row above is all 60. Bench output is now written outside
  the repository and copied in when a run is complete.
