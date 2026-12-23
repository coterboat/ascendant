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
without one plays today's path and Magic tab in the same game. Built so far: **the Aurel Crown**.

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
- Tests: `tests/test_deep_research.gd` (19).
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

**The research economy as built** (Crown): capital 5, 1 for every two other provinces, Scriptoria (1 for each keep and citadel),
2 while the ruler ends the turn in the capital. Not built: lore sites and finds (they need the maps lane's provinces), a caster
studying (the caster lane).

**The computer.** It draws a road from its build and the land round its capital (weights 1 to 7, every road possible), walks
Opening, a Work, the Oath, the Becoming, then the mending node, the second Work, the rest of the Common Lore, the Height, and
then the Openings and Works of the other roads, its pair first. Not built: the two interrupts (mending when wounded, watch when
raided) and the rival's road as a weight.

### Suite

(filled in when the full run is done)

### Bench

(filled in when the bench is done)
