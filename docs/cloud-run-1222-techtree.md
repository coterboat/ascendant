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

(filled in as it lands)
