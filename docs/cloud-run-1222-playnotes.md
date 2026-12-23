# Cloud run 2026-12-22: the owner's notes while he plays

Branch `claude/ascendant-playnotes-1222`, from `claude/ascendant-harvest-1222` a52f85e (the build Alex is playing). One run of commits per
note, each built and tested on Godot 4.5.1 and pushed before the next is started. No rule, number, default or computer-play change;
the one file under `rules/` with a change of substance is `rules/fog_rules.gd` (a view that failed to load, below), and
`rules/auto_battle_resolver.gd` gained a counter used only to measure.

## HANDOFF (kept current; written for the morning of 12-23)

**Head:** the tip of `claude/ascendant-playnotes-1222` (this handoff is the only change after 0cf104a). **Whole suite on 0cf104a:**
2765 passed, 0 failed, 258 files (`tools/test_parallel.sh`, Godot 4.5.1); `tools/compile_check.gd` 708 scripts, 0 failed. Three-seat
bench games: before the fog fix one of sixteen played (games 0-15) failed to load a view; after it, that game and twelve more (16-27)
play with none. Games 0-7 and 9-15 were not replayed after the fix (a view that loaded before is unchanged by it).

### To try first, in the order a game brings them

1. **Army tags and the marks on the plates (notes 2, 5).** On the 3D board each of your armies' plates is filled in your colour, with a
   ring while it has no orders and a tick once it has. Hover a plate: it lights, and a tag over it says who is in it. An order is one
   line everywhere (card, tray, Plan): "→ Thornvale · turn 3 · likely win". The Plan shows the same recruit twice as one line
   ("1–2 Recruit Crossbowmen ×2 · 20 gold").
2. **The gold (note 8).** The top bar reads "Gold 17 left of 45 (+14 per turn)" and goes down as you queue recruits; a unit you
   can't pay for is greyed, with the sum in its hover.
3. **The Armies panel: R (note 1).** Every army of yours, ruler first: where it is, its orders in one line, fighters, strength, and
   "+15 hp next turn". Click a row: the army is selected, the board flashes where it stands, and "March to" buttons are under the row.
   N goes to the next army without orders, Shift+N back. "Rival armies in sight" at the foot lists what you can see.
4. **Merge, three ways (notes 4, 10).** Two armies in one province: (a) drag one's plate onto the other's on the board (three or
   more fold behind a "+2" chip: hover it to open the group first); (b) in the Armies panel, "Merge into the Crown's 1st · 7
   together"; (c) the card's "Merge into ...". At once there is one plate, one row, one roster, and the army marches the same turn.
   Undo: the "× Merge" line under the row, the tray chip's cross, or Cancel muster.
5. **Split (notes 4, 10).** Armies panel, "Split…": − and + a kind of fighter, then "Split off 2 as a new army · 2 stay". The new
   army stands at once with its own plate and row, selected, ready to march. An army marching in this turn shows greyed, "joins
   when it arrives · next turn". With hired commanders on, the ruler's Join and Leave are said in words under the row.
6. **Health next turn (note 7).** A wounded fighter's bar carries a lighter green piece with a notch: what it mends by next turn.
   The army's card says "Mends 15 hit points by next turn" or why not; order a march and the green goes at once.
7. **The storm toggle (note 13).** Besiege a fort: a "Storm" toggle sits over the fort on the board and applies to every army of yours
   there that has no order to march out. On the card the odds are one line ("Storm now: likely win, 88%...").
8. **A captured fort (note 9).** Its plate and its Recruit button read "Recruits from turn N" until it takes recruits; on the first
   turn it does, the Chronicle has a card "Stonegate can recruit now".
9. **Rival marches (note 11).** When the turn plays out, a rival's march you could see is an arrow in its colour with its size; an army
   that comes out of the dark is a drop-in arrow with no direction (the fog rule is unchanged). If you lose a fort, the camera frames
   it, below the playback bar, and the caption steps aside from the arrows.
10. **Watch and the battle (notes 3, 6).** Watch plays by itself; the label reads "Round 3", with no "of at most N".
11. **The delay after selecting an army (note 12)** should be gone: the small odds marks now wait for the pointer to rest.

Also: `Review Table.cmd` at the repository's top opens the Review Table on Windows.

### Not done, and decided not to do (the director agreed, 12-23)

- The turn report's text was left: the Chronicle's cards are already a headline, a sentence and "Details".
- A Plan row does not unfold in place: a click on it opens that order's card at its place.
- The hover forecast still runs its test battles in one frame (splitting `Forecast.battle_odds` across frames under the odds-agree
  tests was not worth the risk; the delay reported was the quick-odds churn).
- No multi-select or "all idle" order; no drag on the 2D map; the split picker takes fighters from the back of each kind (the card's
  portraits pick one exactly) and has no engines; the caption only steps sideways.
- `AIFog.trusted_view` still prints "the view without its old ghosts does not load" in some three-seat games and falls back: computer
  play, left to the pace lane.

### For whoever works here next

- **Done and pushed:** note 1 (the army view), note 8 (gold left to spend), note 3 (round label), note 6 (Watch plays by itself), note 12 (the churn after selecting an army), note 5 part 1 (the glance line; card, tray, Plan and hovers cut down), `Review Table.cmd`, note 11 (rival marches drawn; the lost fort framed), note 13 (the storm toggle over a fort), note 2 (army tags on the map), note 7 (next turn's healing on the unit bars) and note 9 (a captured fort says when it recruits), on the harvest lane's rules, merged at 31d0c98; notes 4 and 10 (merging says it is at once; Join and Leave the ruler in words, on the commanders lane's rules, merged at 9a8e41a; part 2: the board, the Armies panel and the card show a merge or split the moment it is ordered, with a Merge button in the panel; part 3: drag a plate onto another to merge; part 4: Split from the Armies panel with a picker), note 5 part 2 begun (Plan groups the same recruit, recruit/muster hovers and the storm line cut). Last full suite: 0cf104a, 2765 passed, 0 failed, 258 files.
- **`tests/test_plate_anchors.gd`** failed in 2 of 5 full runs, a different plate each time, never alone. Found: its probe read plate
  positions 30 frames after framing the map, but a headless frame takes no fixed time and the armies' far-zoom stand blend is timed in
  seconds (0.35), so beside a full suite it could read plates in mid-move. The probe now waits until the positions read the same three
  times running. If it goes red again, that explanation was wrong.
- **Suite:** `tools/test_parallel.sh`; a52f85e was 2650 passed, 0 failed in 243 files. By the director's word (12-23), a small fix is pushed on
  its own affected test files, and the whole suite is run once per batch of pushes; each note below says which it had.
- **Pictures:** `tools/shots/playnotes_shots.gd` (scene `n1`; `--scale=1.25` is Large text, `--seat=candlewake` a new game from that seat).
  The cloud's software renderer is brighter than a real card, and its trees are white dots.
- **Traps:** the looks lane (`claude/ascendant-factionui-1222`) is changing theme and panel styling. This lane takes every colour and frame
  from `UiPalette` and `TableHud.plaque_style` and edits neither. It does touch `ui/table_layout.gd` (one new floating piece) and
  `world3d/board_overlay.gd` (the army plates); if that lane restyles the army plates, the fill in `_build_army_plates` is the line to merge by hand.
  A chip or plate that gets wider moves a stack off its province: `tests/test_plate_stack.gd` catches it.

## Note 8: the gold on screen did not go down (a bug)

His words: "The gold is not updating on the UI in real time. When I select recruit knights, it doesn't actually bring the gold down. It just
places the knight ready to recruit, but then gold doesn't go down. So it looks like I still have 47 gold, but I'm still able to click knights,
and then I'm getting an error message." And: "it thinks I have fewer gold than I actually do ... Some variable is off somewhere."

**Reproduced on 4.5.1** (so not an engine difference): the Crown, 47 gold, Knights at 20, clicked five times at the capital.

| click | treasury | queued | the top bar showed | the check compared against | answer |
|---|---|---|---|---|---|
| 1 | 47 | 20 | Gold 47 | 47 | queued |
| 2 | 47 | 40 | Gold 47 | 27 | queued |
| 3 | 47 | 40 | Gold 47 | 7 | "Knights cost 20 gold, but you only have 7 gold left." |

**Which figure was wrong: the top bar.** The check's arithmetic is right (47 less the two Knights already queued is 7), nothing is counted
twice and nothing hidden is reserved; gold-paid rituals and Fortify are the only other things that take gold, and both are in the same sum.
The bar showed the treasury and was only redrawn when a turn began. The "error" was the rules' polite refusal on the card, not a script error.

**Fixed:** one figure, `OrdersController.spendable()` (treasury, queued, left).
- The top bar: "Gold 7 left of 47 (+14 per turn)" the moment an order is queued or cancelled; "Gold 47" again with nothing queued.
- The recruit rows: a unit the gold left can't pay for is greyed; its hover says "Needs 20 gold: 47 − 40 queued = 7 left."
- A refusal that still happens (a "x5" that runs out part way) ends with the sum: "(47 − 40 queued = 7 left.)"
- The card's "Gold after recruits" and the Plan's foot already read the same forecast; `tests/test_gold_left.gd` holds all three to it.

Tested: `test_gold_left` (3 new), `test_map_screen`, `test_table_hud` (one expectation updated: the bar now leads with what is left),
`test_fort_panel`, `test_order_status`, `test_map_mandates`, `test_plan_page`. Still wrong: the Fortify button and the "x5" buttons are not
greyed by the same figure (they refuse, with the sum). To see it: select your capital, Recruit, click Knights and watch the top left.

## The bench's "the view of X does not load" (a bug; the pace lane's three-seat games)

The pace lane: about 30 of 120 three-seat computer games print "FogRules.view_state: the view of beasts does not load: Province holds
armies of its owner and of another faction, but no siege is recorded there", after which that seat has no view for the turn and the
simulator stops on a null ("Nonexistent function 'find_faction' in base 'Nil'").

**Reproduced here** (their seed did not show it on this branch, the rules having moved; game 8 of
`ASCENDANT_LAND=1 godot --headless --path . -s tools/autoplay/three_way.gd -- --games 9 --from 8 --seed 1` does, on turn 19).
**Cause:** the Clans remembered a Candlewake army at Gloamwood from turn 9; on turn 19 they learned the Crown's ruler was there (the
province is the Crown's, no fort). The view held both. An owner's army and another faction's stand together only as a recorded siege
at a fort, so the state refused to load and the seat was handed nothing.
**Fix (`FogRules.possible_stand_ins`, in building the view):** where both sides would stand in a province with no siege the view can
show, the remembered armies of the side seen longer ago are dropped (they left or fell; had they stayed there would be a siege). Only
remembered stand-ins are dropped, never an army in sight, a sighting of this turn, or the viewer's own. Nothing new of the true state
is read. A view that loaded before is unchanged (every case this touches was a view that failed), so no recorded game moves.
The same game now plays through with no error. Tested: `tests/test_fog_possible.gd` (5).
**Not touched:** `AIFog.trusted_view`'s own message ("the view without its old ghosts does not load: ... records a siege since turn 11,
but ... are not both there"): there the computer falls back to the view with its ghosts, which is computer play, the pace lane's. Told.

## Notes 4 and 10, part 4: Split from the Armies panel

The director (12-23): "Split from the Armies panel with the fighter picker."

Under the selected army's row, "Split…" opens a picker: a line a kind of fighter with − and + ("Spearmen − 1 of 2 +"), and one button
that says what a press does: "Split off 2 as a new army · 1 stays" ("Pick who goes" with nothing picked, "Someone must stay" with
everyone). A press is the card's own split (a transfer to a new army): the new army stands at once with its own plate and its own row,
is selected, and its "March to" buttons and "Merge into" are under its row. Undo: the "× Split" line, the tray chip, Cancel muster.
Engines are not in the picker (the card's stepper sends those); a ruler's own army and an army of one are not offered it.

Picture: `10_split_from_panel_strip.jpg` (real pointer). Tested: `tests/test_army_view.gd` (23, two new).
**The 2D map** (cb0e94c+1): its army badges follow the queued musters as the 3D plates do: merged is one badge with everyone, a split
two, a cancel back; only the viewer's own badges are rebuilt (`ProvinceRegion.show_own_armies`). Tested in `tests/test_army_view.gd` (24).
**An army marching in** (the commanders lane, from the director): musters come before marches, so a merge with an army that arrives
this turn waits a turn. The Armies panel now says so under the row, greyed: "Merge into the Crown's 3rd: joins when it arrives · next
turn" (from both armies' rows), with the reason on hover. No rule changed.
**Not built:** dragging a badge on the 2D map; picking individual wounded fighters (the picker takes from the back of each
kind; the card's portraits pick exactly).

## Notes 4 and 10, part 3: drag a plate onto another; the storm line

- **Drag to merge (the director, 12-23: "the ways in a player will try first"):** hold one of your armies' plates on the 3D board and
  drag it onto another of your armies in the same province. The plates it can go into wear a gilt ring, a line runs from its plate
  to the pointer, and over one of them the words read "Merge into the Crown's 1st". Let go: the same muster as the card's and the
  panel's (same refusals, same tray token, same undo), and the army they became is selected for its march. Three or more armies fold
  behind a "+N" chip: hovering the chip opens the group as before, a plate dragged over the chip opens it too, and the group stays
  open while a plate is held. A press and release without moving is still a click. The plate's hover says "Drag it onto another of
  your armies here to merge them."
- **The storm line on a besieger's card** is one line: "Storm now: likely win, 88%, 21 of 24 test battles" / "Storm ordered · ...";
  what the tick does is its hover (note 5 part 2).

Picture: `10_drag_merge_commanders_strip.jpg`, taken with the real pointer in a game with hired commanders on, so the merged army's card
reads "Led by Ser Osric Bellamy, Knight Captain · Leads 6/6". Tested: `tests/test_army_view.gd` (21, one new: targets, a click is not
a drag, a drop on nothing, a drop on the plate, undo), `tests/test_selection_cards.gd`.
**Not built yet:** Split from the Armies panel with the fighter picker; the 2D map showing armies as mustered; dragging onto a rival or
a province does nothing (marching is still a click on the land).

## Note 5, part 2 (begun): the Plan groups, recruit hovers, muster hovers

- **The Plan groups the same recruit:** two Crossbowmen ordered at one fort are one line, "1–2 Recruit Crossbowmen ×2 · 20 gold" (the gold
  summed, numbered by both; the cross takes one back). `PlanModel.rows`; the sentences underneath are still one an order.
- **Recruit rows' hovers** are held to a hover's length with their codex link kept (the Sunstone Adepts' was 35 lines).
- **One recruit is named as one:** "Recruits ordered: 1 Spearman joins you at Crownkeep" (it said "1 Spearmen join").
- **The muster hovers** (Merge, Split, Swap) were nine lines after note 10's rewording and failed `tests/test_tooltip_diet.gd` on the pushed
  heads 4086bf9 and da001a3 (my miss: found by a wider run, not by the files I had run). Now: "Merge everything in this army into your
  partner army: X (this army) goes into Y. They are one army from then on: march Y this turn and everyone goes. At once, and it costs
  no turn: the armies you see and order now are the armies after it."
- **Tried and taken back:** cutting every codex-linked hover to 14 lines in one place. 23 tests failed, rightly: the breakdown hovers
  ("every number has its breakdown") are the layer where the detail belongs. Hovers are cut where they are prose, one by one.

Picture: `5b_plan_grouped.jpg`. Tested: `tests/test_plan_page.gd` (15, two new), `tests/test_text_diet.gd` (8, two new).
**Still to do in part 2:** the province card's facts (lean already: 61 words at the capital), the turn report, the storm forecast, a Plan
row that opens, the hover forecast's test battles spread over frames.

## Notes 4 and 10, part 2: a merge looks done the moment it is ordered

The director's word (12-23): "rewording is not enough ... the merge must LOOK done the moment he orders it."

**Built (no rule changed; a muster was already carried out first in the turn):**
- the 3D board now stands the armies as the queued musters leave them (`MapScreen.board_state()`, the same board the orders screen
  already planned on). Order a merge and at once there is one plate with both counts and one formation; order a split and the new army
  stands as a second plate at once; cancel the muster and the board goes back;
- the Armies panel has a button under the selected army for each army it can merge with: "Merge into the Crown's 1st · 7 together".
  One click; the panel then has one row, the merged army is selected, its card shows one roster, and its "March to" buttons are right
  there, so the march is the next click, in the same turn;
- undo is the "× Merge" order under the row, the tray's chip, or "Cancel muster" on the card.

Picture: `10_merge_at_once_strip.jpg` (two armies; one click; marching, same turn). Tested: `tests/test_army_view.gd` (21, one new: merge
from the list, one row, marches the same turn, cancel splits it back) and 64 board, muster, fog and playback files, 632 passed.

**Not built:** dragging one plate onto another on the map (the panel button and the card's drag are the ways in); a picker for which
fighters split off from the panel (the card's Split has it); "Leads 7/6" shows on the card only in a game with commanders switched on
(the commanders lane's flag), and the picture's game has it off; the 2D map still shows armies as they stood at turn start.

## Notes 4 and 10: merging, splitting, and the ruler's army (part 1: the words)

His words: "It's also unintuitive to me how to merge units into my ruler's army and vice versa." And: "Merging armies should be
instantaneous. You shouldn't have to waste a turn."

**How it works today, written down** (the rules' own text, the code, and the commanders lane's reading agree):
- Two armies of yours in one province can muster: **split** (the fighters you tick, or the back half, become a new army), **transfer** (drag
  fighters to the other army), **merge** (everything into the other army), **swap commanders**. All of it is on the army's card under
  "Armies here".
- **A muster already costs no turn.** Musters are carried out first when the turn resolves, before any march, and the orders screen plans on
  the board after them: a split's new army exists at once and can be marched this turn; after a merge the army that was joined marches
  this turn with everyone in it. Only the army merged IN has no march of its own, because it is no longer a separate army.
- **Why it felt like a wasted turn:** the words. The button read "Merge all into the Crown's 2nd · no march", its hover "can't march on its
  own this turn", the status "Merge ordered. X can't march on its own this turn", the card "merges ... when the turn ends".
- **Recruits** join the armies at the fort they are bought at when the turn ends (a new army there, or the one the card names), and can be
  merged from the next turn.
- **The ruler:** on this branch a ruler travels alone; its army takes no units and never musters ("A ruler travels alone: it can't be
  split, merged or swapped"). So merging units into the ruler's army was impossible, which is why he could not find how. Alex has since
  said a ruler should be able to do both; that rule is the commanders lane's (`OfficerRules`, on `claude/ascendant-commanders-1222`).

**Done in this part (no rule changed):** the words now say what happens. Button: "Merge into the Crown's 2nd · they march as one". Hover:
"... at once ... From then on they are one army: the Crown's 2nd can still march this turn, and takes everyone with it. It takes effect
at once ... It costs no turn." Status: "Merged into the Crown's 2nd: march it and everyone goes." The merged-in army's card: "Merged into
X (order N in your tray): they are one army now. Give X its march and everyone goes." Trying to march the merged-in army: "X is part of
Y now ... March Y, which takes everyone with it, or cancel order N to keep them apart." Undo is the order's token in the tray, as before.

**Part 2, the ruler (commanders lane merged at 9a8e41a; its rule, `OfficerRules`, in games with "hired commanders" ticked):** nothing is
ordered to join or leave a ruler. The ruler leads the first army without a commander that it stands with, and rides alone by marching
off. So Join and Leave are marches, and the Armies panel says them in words under the selected row (the army card's "Led by ..." line is
the commanders lane's): for an army with no commander next door to the ruler, a button "Join King Corvane I at Crownkeep" (it orders
that march); for the army the ruler leads, "Led by King Corvane I, who rides with this army's march." and "Leave: select King Corvane I";
for the ruler, "... leads the Crown's 1st. To leave it, march ... alone." or "... rides alone. To lead an army, stand with one that has
no commander.", with "Join the Crown's 3rd at Westwatch" for each such army next door. Tested: two more tests in `test_army_view` (19).

**Not done yet:** a count-or-type picker beyond ticking portraits and dragging; any change to the simultaneous-turn rules (none is needed
for "instant": the board already shows the armies as they will be).

Tested: the muster, odds, status and newcomer test files, with these expectations changed to the new words: `test_newcomer6_teach`,
`test_odds_agree`, `test_order_status`, `test_muster_card`.

## Follow-ups the director asked for (12-23)

- **A rival that comes out of the dark** (his decision: a march that ends in land the seat owns or sees should be seen arriving). Looked at
  first: every province next to your own land is in your sight, so a one-step march into your land is always seen leaving, and was already
  drawn whole. What was not marked is a rival turning up in a province you can see into from one you cannot. The seat's report already
  held that as a new sighting; the board now marks it during the Movement phase with an arrow dropping straight onto the province in the
  rival's colour, with its size as the seat sees it. **It is not drawn from a border, and the fog rule is unchanged:** a direction of
  approach would tell the seat which hidden province the army left, and the fog-proof tests exist to hold that a rival's hidden orders
  never change what a seat is shown. If he wants the direction shown all the same, that is a fog rule change with those tests rewritten.
- **A rival's arrow carries its size:** the plate's own words beside the arrow's start ("≈5" for a glimpsed column, the count where the
  seat knows it).
- **One of a unit is singular** on the army tags: "1 Fangthrower", "1 Crossbowman".
- **The fog sighting is one line on the order's hover card** ("about 12 (9-15)..."), before the glance lines; the card may now be 12 lines.
- **The storm toggle grows with the zoom**, from the smallest text a player reads at the whole map to a large button close up.
- Not done yet: moving the playback caption off an arrow (the frame now keeps the action below it, but the caption is not moved).

Tested: `test_rival_marches` (a fifth test: an arrival out of the dark is marked where it lands and never where it came from),
`test_army_tags` (a fifth), `test_storm_toggle` (a fourth), `test_text_diet` (its fixture is now a real seat's view under fog).

## Note 7: how much health comes back next turn

His words: "It's also not clear when or how much health a unit is going to get back from waiting its turn. So that needs to show up. Kind
of how Total War does it: let's say a unit has 25% of their health. If they're going to recover another 25% of that health the next turn,
it'll show green, showing where that bar would be the next turn, what that gap looks like."

**The rules are the harvest lane's** (merged at 31d0c98: `MendRules`, resting on in a new game). The bars read one function,
`MendRules.forecast(state, faction, orders)`, through `OrdersController.mend_entry`, worked out once per change of orders. It covers every
source (rest, a province rule, Mending Light, the ruler's own healing, blessings, curses, a guttering flame). No rate is written in the
interface or its tests.

**Built** (`ui/cards/unit_strip.gd`, on the army card, the "Armies here" rows and wherever the strip is drawn for your own army):
- each unit's bar keeps its solid part and gains a lighter, hatched segment with a notch at its end, up to where it will be when the next
  turn begins. The hatch and the notch are the non-colour cue. A fighter that will LOSE hit points (a guttering flame, a curse) gets a
  hatched red segment back from the end of its bar;
- the unit's hover starts with one line: "2/8 hp · +6 next turn (Rest +2, Mending Light +4)", then the forecast's own sentence ("Resting in
  your fort at Crownkeep: each wounded fighter mends 15% of its full health.");
- when nothing comes: "2/8 hp · no healing next turn" and the forecast's reason ("It marches this turn, so it doesn't rest."); at full health
  "8/8 hp · full"; an army that fights this turn shows no segment and says "fights this turn" (the forecast is then only what it would get
  unhurt);
- order a march and the green goes at once; cancel it and it is back. Rivals' bars carry nothing.

**Made bigger on the director's word (12-23: "too small to be the thing he asked for"):** the unit bars are 9 px tall (they were 5) and
next turn's part is a clearly lighter green with the notch (the hatching did not read and is gone). The army says it as a whole in three
places: the card's line ("Mends 15 hit points by next turn. Resting in your fort at Crownkeep: each wounded fighter mends 10% of its
full health." or "No healing: It marches this turn, so it doesn't rest."; the line is the harvest lane's, reworded), its row in the
Armies panel ("+15 hp next turn" in green, "no healing" in grey), and a small green up-tick on the lower corner of its plate on the
map, with the amount in the plate's hover. All from `OrdersController.mend_glance`, the same forecast. Harvest's lower rates
(9b990b4: a tenth a turn in your own fort) are merged, so the sentence in the picture is the game's.

Picture: `7_health_next_turn.jpg` (card, map plate and panel: resting, then the same army ordered to march). Tested:
`tests/test_mend_bars.gd` (6). Still wrong: the unit hover under the two new lines is still the unit's full description, cut to 14
lines; the up-tick is small; no figure for the realm as a whole.

## Note 9: a captured fort cannot recruit at once

His words: "It's also not immediately obvious that you can't start recruiting upon capturing a fort."

The wait is the rules' (`SiegeRules.recruit_wait`, harvest lane; it is one turn there now). The interface reads the turn from it and
never writes a number. **Built:**
- the fort's plate on the map wears "Recruits from turn 6", always on, until it takes recruits (the 3D board; only for its owner);
- on its card the Recruit button stays in its place, greyed, and reads "Recruits from turn 6", with the rules' sentence on hover ("You took
  Stonegate on turn 4: it takes recruits from turn 6 (next turn).") and the codex entry for taking a fort;
- the capture's line in the turn report already said "can recruit there from turn N" (checked, unchanged), and the march forecast into a
  fort already says "you can recruit there from turn N".

Picture: `9_recruits_from_turn.jpg`. Tested: `tests/test_recruit_wait_ui.gd` (4). Not done: the 2D map's plate.

**The other end of the wait (12-23):** on the first turn the fort takes recruits, the Chronicle's "Needs you" has a card "Stonegate can
recruit now" ("Stonegate takes recruits from this turn: you took it on turn 4. Select it and press Recruit."), which goes when a recruit
is ordered there, and the turn after. The rules write no event for it (the harvest lane said to derive it), so it is read from the
state: `ChronicleModel.fort_ready_needs`. No picture.

## Note 2: what an army is, and who is in it

His words: "I like that I can select armies by clicking on them, above a fort or wherever they are on an area. I just want that to be a
little bit more obvious, like what those armies are and even who's in them."

**Kept:** an army is still clicked where it stands; no plate changed size or place.

**Built** (`world3d/board_overlay.gd`, the 3D board):
- **A tag over each army's plate** while the board is zoomed in enough to show its figures (the same switch that swaps the far-zoom stands
  for the units, so zoomed out to the whole map the plates stand alone as before): the plate's own count, who leads it, and its two most
  numerous unit types with their numbers: "4 · Knight Captain · 1 Crossbowmen, 1 Knights +1". A ruler's says whose ruler it is.
  The tags of every army in a province stack above the plates there, top to bottom in the plates' left-to-right order, each edged in its
  owner's colour and starting with its plate's count, so two armies on one fort are two separate lines and two separate plates to click.
- **The plate lights under the pointer** (the selection's white border, a lighter fill); the hand cursor and the white selected border were
  already there. With note 1: your own plates are filled in your colour and wear the orders ring or tick.
- **The hover is the roster in a short card:** fighters and rough strength, orders, what a click does, every unit type with its number;
  held to 14 lines with the codex link kept (it was a screen tall).
- **Rivals:** a rival's army in clear sight has a tag like yours. A glimpse or a remembered ghost has none: its plate says "≈20" and nothing
  lists units the seat has not counted.

**Garrisons:** this game has no garrison apart from armies; the armies standing in a fort are its garrison. A Free Hold's garrison is an
army too and gets a tag when seen clearly.

**The two things he praised, left alone and already held by tests:** besieging armies spreading out round the walls
(`tests/test_board3d_sieges.gd`, the camp ring) and the swap between the stand and the units as the zoom changes
(`tests/test_board_polish.gd`, the stand switch and its blend). Both files pass on this build; the tags follow the same switch.

Picture: `2_army_tags_before_after.jpg` (the same camera on a fort with the Clans' garrison and two of the Crown's armies: before; after;
after with the pointer on a plate). Tested: `tests/test_army_tags.gd` (4 new) and 16 plate, board and codex test files.
Still wrong: "1 Fangthrowers" (a unit's name is already plural, a count of one reads oddly); the tags are text, not unit icons; with four
or more armies folded behind a "+N" chip only the plates showing have tags; the 2D map has none of this; at the whole-map zoom there are
no tags by design, so "who is in it" there is the hover or the Armies panel.

## Note 13: the storm toggle over a fort

His words: "When a fort is ready to siege, there should be a big button hanging over the fort that's basically a toggle saying storm at
the end of this [turn]." And: "that would take all armies that don't have move orders out of the province to automatically go inside and
attack the fort."

**How storming works today (no rule changed):** a storm is already the FORT's order, not an army's: one `SiegeOrder` for the province, and
every army of yours there, and every one marching in this turn, takes part. An army you order away keeps its march and is left out. So
what he asked for is what the rules do; it was reachable only as a "Storm now" tick on an army's card or in the fort panel.

**Built** (`world3d/board_overlay.gd`): one toggle hanging over each fort someone else holds where an army of yours stands, or onto whose
walls a march of yours is queued. Line one is the state, "Storm at end of turn" or, lit, "Storming at end of turn". Line two is the glance:
"2 armies · likely win 23/24 · ~4 of 7 fall · walls 3". One click each way, through `MapScreen.set_storm`, the same call as the card's tick,
so the tray ("1 Storm Stonegate"), the board token, the Plan and the cards agree. Order one of the armies away and it drops out of the
count and the odds ("1 army · likely loss · ..."); cancel that march and it is back. While the rules refuse a storm the same spot says
"No storm this turn" with the walls, greyed, and the rules' reason on hover. The odds are worked out while the player rests (note 12's
pace), never on the click; building the toggle fights nothing.

**The question about other orders:** the only orders that keep an army in the province are a ritual (Cast) and a muster (split, merge);
neither stops it storming, and the rules count it in. A sally is the garrison's, not the besieger's.

Picture: `13_storm_toggle.jpg` (off, on after one real click, one army ordered away). Tested: `tests/test_storm_toggle.gd` (3 new) and the
30 plate, board, siege, fort and tray test files. Still wrong: the toggle is on the 3D board only (the 2D map keeps the card's tick); it
finds a spot clear of the plates but does not grow or shrink with zoom; at the whole-map zoom several besieged forts close together
would crowd; "storm from turn N" is not said when a storm is refused, only the rules' reason on hover.

## Note 11: rival armies were not seen to march

His words: "I also cannot see enemy armies walk, or march. I can only see mine. So if I have vision of an enemy army going into a certain
place, I need to be able to see them walk into it. For instance, I had a fort. I saw the army next to me, in the adjoining region. I moved
all my units out of the fort, and then I lost all vision of the enemy army marching into the fort. I didn't see any animation on my screen."

**His case staged and looked at first** (the Crown holds a fort at Westwatch and sees the Clans at Stonegate; the Crown marches out, the
Clans march in; with fog and without):

- **The report had it.** The Crown's own report says "Westwatch fell to Thornmane Clans unopposed: its defenders (the Crown's 1st) marched
  out to Crownkeep, and its army marched in", in a fog game too. So a fort is not lost with nothing said. Not a bug there.
- **The playback had it too**, in its plan: the Clans' march from Stonegate to Westwatch, then the capture. The figures do walk.
- **Why he saw nothing** (`11_rival_march_strip.jpg`, top row): (1) with no battle in the turn the camera framed only the viewer's OWN columns,
  so the rival walking into the fort he had left was in frame by luck; (2) the playback bar and its caption stood over the top of the frame,
  here exactly over the province the rival marched from; (3) plates are hidden while a turn plays, so a rival's march was a few small figures
  on a far road with no arrow, while his own marches are the ones he had just drawn arrows for.

**Fixed** (`world3d/board3d.gd`, `world3d/board_overlay.gd`):
- every march of the playback has an arrow along its road while the Movement phase plays: white for yours (as your queued moves), the
  owner's colour for a rival's;
- a province the viewer loses or takes is action for the camera, with the column that walks into it, like a battle is;
- the action is framed in the part of the board the playback bar and caption leave free.

**The fog rule, as it stands and unchanged** (`FogRules.filter_events`, `Playback._seen_marches`): a rival's march is shown when the province it
LEFT was in the seat's sight as the turn began (a glimpse is enough). It walks the whole way when the seat sees that faction where it ends,
else to the border, where it fades. It is drawn from the pooled, rounded sighting, never the true army. A march that starts under the veil is
never drawn, whatever it walks into: its arrival is a new sighting, and a capture of your land is still reported.

**Not done, and it needs a word from him:** the director asked for a rival seen at the START or the END of its move. The second half (a
march out of the dark into land you hold or see) is a change to what the fog rule shows, with its fog-proof tests behind it. I have left the
rule alone and say so here. After losing a province the seat keeps a remembered ghost of what it last saw there ("... turns ago"), as before.

Picture: `11_rival_march_strip.jpg`, three frames of the same turn before, after, and after with fog on. Tested:
`tests/test_rival_marches.gd` (4 new: the seat is told of the march and the lost fort with fog and without; a march from under the veil is
not shown; the board has an arrow for every march of the playback and none outside it; the frame holds the province the viewer lost and
ignores a far capture that is not the viewer's), and the 13 board and playback test files. Still wrong: the caption is translucent over the
map and can still sit on part of an arrow; at 4x the Movement phase is short; a rival's arrow does not carry its size.
To see it: any turn in which a rival you can see moves; in his case, empty a fort next to a rival army and end the turn.

**The caption and the arrows (12-23, the director: "move the caption, not the action"):** while a march arrow passes under the place
the Table gives the phase caption, the caption steps sideways by the least it must (40 px at a time, inside the framing area) and goes
back when the arrow is gone (`BoardOverlay.caption_shift`, pure; tested in `tests/test_rival_marches.gd`, 6). Picture:
`11_caption_clear.jpg`. It only steps sideways: an arrow that fills the whole width under the bar would still pass under it.

## Note 5: too much text (part 1: the glance line, the card, the tray, the Plan, the hovers)

His words: "There's also too much text on the screen. I get what it's trying to do with just telling me exactly what's going to happen...
there's just a lot of shit on the screen. And it makes sense." And, with his screenshot: "where all of the how-much-detail is there for what
the Crown's 3rd [at] Crownkeep is doing, that should be like what happens when you hover over. It should be very simple at a glance. I
should be able to know exactly what that force is doing."

**His screen staged again** (`tools/shots/playnotes_shots.gd`, scene `n5`: the Crown under fog, an army ordered into a neighbour's garrison,
two recruits, the army's card and the Plan open), counted by the script on the build before and after:

| | before | after |
|---|---|---|
| words on the army's card and the Plan together | 528 | 259 |
| the hover of the army's order line | 53 lines, 530 words | 9 lines, 51 words |
| the hover of its tray token | 75 lines, 714 words | 7 lines, 40 words |

**The three layers, built once** (`ui/order_glance.gd`, read by the army's card, the tray, the Plan and the Armies panel from the forecasts
already cached; no test battle is fought for it twice):
- **At a glance:** one line an order. "→ Rivermarch · turn 2 · likely loss", "Recruit Crossbowmen · 10 gold", "Research: Drillyard · done turn 4",
  "Cast Bloodrot on Crownkeep", "Split · the Crown's 1st". A verdict to stop for is in red.
- **On hover:** a card of at most 8 lines: the title, the line, which army and from where, and the march's three glance lines (who you fight,
  the odds and what they cost, the ground or the caveat that changes the verdict). The codex link under it is where the rule is.
- **The long paragraph** is the "i" of the march forecast only, and it is cut to 14 lines with "… The rest is in the Codex".

**What changed where:**
- Army card: the order is the glance line (it was the paragraph). The two standing instructions ("Hover a province next to this army...",
  "Orders you give here are checked at once...") show in a first game only; their room stays, so nothing moves when a result comes.
- Hovering the province an army is already ordered to showed, in red, "can't be ordered: it already has a move order". It shows that
  order's own glance now.
- Tray tokens and the board's order tokens: the short card on hover. A folded recruit token: its lines and the gold sum.
- Plan: one line an order, the same line; no second line. The gold foot is "Gold 45 − 20 = 25 · next turn 39", the sentence and the
  breakdown on its hover. The intro sentence shows in a first game only.
- `TooltipText.capped`: the cut any long hover gets. `tests/test_text_diet.gd` (6 tests) holds every order's line to one line and 64
  characters, every order hover to 8 lines, every march forecast's "i" to the cap, on a fog game.

**The setting he saw:** "Review before sealing: Your first game" is not a wordiness setting. It only decides whether End turn opens the Plan
first (your first game, always, never), and a fresh install starts on "Your first game". There is no wordiness setting; the short form is
now what everyone gets, and a first game keeps its instruction lines.

**Not done yet, said plainly:**
- The picture is of a FIRST game, so its card still carries the two instruction lines; past the first game the card is shorter than counted.
- Identical orders are not grouped in the Plan ("2-3 Recruit Crossbowmen ×2"): each keeps its line and its cross.
- A Plan row does not expand to the full sentence; the sentence is the march forecast's "i".
- Lost on purpose, and worth his eye: under fog the long hover listed each guess behind a forecast ("about 12 (9-15)", the spell a rival
  mage is assumed to cast). On screen now is only the line that changes the verdict ("if they have as many as 20: likely loss"); the rest
  is the Codex's general entry. If he misses the specifics, the place for them is one more line on the hover card.
- Not touched yet: the recruit panel, the battle forecast before a storm, the turn report, the province card. The cap is not yet applied
  to every hover in the game, only to forecasts and orders.

Pictures: `5_text_before_after.jpg` (1600x900, the same staged turn, the order's hover showing on the right), `5_text_large_text.jpg`
(Large text). Tested: `test_text_diet` (6 new), and 78 test files that read order text, cards, the tray, the Plan or hovers, with these
expectations changed to the new lines: `test_order_tray` (3), `test_plan_page`, `test_gold_left`, `test_army_view`, `test_army_names_ui`,
`test_fog_ui`, `test_game_screen` (2), `test_muster_card` (none: its hover keeps the muster's forecast). The batch suite then found four
more (`test_round17_fixes`, `test_research_panel`, `test_ruler_panel`, `test_map_mandates`), fixed in the next commit: a road move's line
says its rule and its way ("→ Stonegate (King's Roads, via Westwatch) · turn 2"), a sacrifice's its cost ("· 4 power, keeping 6").

## Note 12: the delay when ordering the fourth, fifth army (a performance bug)

His words: "There's also a lot of delay when I start issuing commands for the fourth, fifth, and so on army, from a certain province to go
attack the same adjacent province. Not sure what's causing all the churn."

**Profiled before fixing** (headless on this box, a whole game screen on the 3D board; the Crown with six and seven armies of 3 and of 12
fighters in Crownkeep, each selected, hovered over Rivermarch's garrison and ordered there; battles counted with a new counter,
`AutoBattleResolver.fights`, and the steps of an order timed one by one):

| step | 1st army | 2nd | 4th | 6th | grows? |
|---|---|---|---|---|---|
| the order itself (card, board, tray, Plan, top bar) | about 80 ms, 24 test battles | 80 ms, 0 | 80 ms, 0 | 80 ms, 0 | no |
| the Plan rebuilt for every order, and every tray hover | 2 ms | 3 ms | 5 ms | 7 ms | no (it reads the cached forecast) |
| the hover over the target (the march forecast) | 50 test battles | 25, 64 ms | 25, 103 ms | 25, 246 ms | **with the joined force**: the same 25 battles, each one bigger |
| **the frames after selecting the army** | **288 test battles** | **288** | **288** | **288** | no: it is as bad for the first as for the sixth |

So the suspicion (the forecast recomputed per card, N or N-squared) was not it: the march forecast is already computed once per set of
armies and shared by the card, the tray, the Plan and the hover. **The churn was the board's quick-odds marks** (the ✓ = ✕ on rival plates,
ticket 16): selecting an army queued a mark for every rival army in clear sight, 24 test battles each, one rival a frame. With twelve
garrisons and armies in sight that is 288 battles over the dozen frames after every selection, each frame held for the length of 24 battles:
about a second at ten frames a second here, exactly while the pointer travels to the province to march to. It is per selection, so the
fourth and fifth army are where it has become unbearable, not where it starts.

**Fixed** (`world3d/board_overlay.gd`): the marks are worked out only while the player rests: nothing within 250 ms of the pointer moving or
a button going down, never two within 120 ms, and the rivals the selected army can reach this turn first. After: 0 battles while the pointer
moves; 48 in the same forty frames when it rests (was 288). The marks' verdicts are the same (the test compares each with the rules' own).

**Not fixed, said plainly:** the hover's own forecast still fights its 25 battles in one go, and they get bigger with every army that
joins (246 ms for the sixth here, with 12-fighter armies; his PC is faster). Making that never block needs the test battles spread over
frames with the verdict filling in, which touches every place a forecast is read; it belongs with note 5's glance line, which will read
the same cache. Not reproduced: anything that grows faster than that. If it is still slow for him after this, the next thing to measure is
his real game (a save would do).

Tested: `tests/test_forecast_cost.gd` (3 new: the sixth converging order costs no more battles than the first and the order itself none;
the forecast is the same whoever asks; the marks wait for the pointer and keep their verdicts), `test_strength_at_a_glance`, `test_board3d`,
`test_fog_board`, `test_autobattle`. No wall-clock assertion: the suite turns those off on a busy machine, so the test counts battles.

## Note 3: "Round X"

His words: "In the battle screen, it says round one of at most eight. It just needs to say round X." The phrase was built in three places:
the battle's banner (`BattlePlayer`), the battle's round label (`BattleSimpleView`) and the battle report's round heading. All three say
"Round 3" now. The 3D stage shows the player's banner, so it follows. The report heading's hover still says how many rounds a battle can
run, and a battle that runs to the cap keeps its own caption line. Tested: `test_battle_player` (1 new), `test_battle_simple_view`,
`test_battle_report_viewer`, `test_battle_stage3d`.

## Note 6: Watch plays

His words: "When I click watch for a battle, it should automatically start playing. I shouldn't have to press play." Every way into the
battle screen is a Watch (the map marker, the Chronicle, the turn report, the next battle of the queue) and goes through `BattleHost`, so
there was nothing to keep as it was: a battle opens playing at the speed set in Settings, and Space or the play button pauses and resumes.
There was no autoplay setting; `BattleHost.autoplay` is the switch in code. Tested: `test_battle_host` (1 new), `test_battle_space` (its
probe expected "paused at the start": now "playing", Space pauses, Space again plays), `test_battle_controls`, `test_battle_of_the_turn`,
`test_endgame_ui`, `test_watch_entry_ui`, `test_turn_flow`, `test_turn_start`.

## Note 1: an army view

His words: "One thing I'll definitely want to have is an army view. Selecting a province and clicking on an army is fine, I just want to be
able to quickly at a glance see where all my armies are. Without clicking on individual provinces." And, a few minutes later: "And I should
be able to control, select them, and do everything from there."

### Why the map was not enough (looked at before building)

`1_map_before_after.jpg`, left side, is the build he is playing: a Clans game on turn 11 with six armies.

1. **Your armies' plates looked like everyone's.** A dark box with a 15 px emblem: the same box as the sixteen province name plates and as a
   rival's army. Only the small emblem and a 2 px border said "mine".
2. **Three or more armies in a province fold to one plate and "+4".** Five of his six armies were behind that chip, with no size on it: the one
   plate that showed said "Ruler".
3. **Nothing said which armies still needed orders**, except the march arrow on an army already ordered.
4. Not the cause: plate size (it reads at both window sizes) and garrisons (the game has none apart from armies).

### What was built

**On the map** (`world3d/board_overlay.gd`), without changing any plate's size, so nothing moves:
- your own armies' plates are filled with your colour (rivals and provinces stay dark);
- a mark on the plate's corner: a gilt ring while the army has no orders this turn, a gilt tick once it has;
- a folded stack of your own has its chip filled too and wears the ring while one of the armies behind it has no orders; its hover says how
  many fighters they are. (The number was on the chip at first, "+4 · 36": the wider chip pushed a stack's plates off its province in
  `tests/test_plate_stack.gd`, so it went to the hover and the panel.)
- the hover of each says it in words, and the board's legend explains the marks.

**The Armies panel** (`ui/army_panel.gd`, `ui/army_view.gd`, `ui/army_roster.gd`): the **Armies** button in the system row, or **R**. Top right of
the board, under the rivals' plaque. One row for each of your armies: the orders mark, name (the ruler's in gilt) and commander, fighters,
province, orders in words ("No orders", "March to Westwatch"), rough strength. The ruler's army first, then by army number; a row never
moves when its army is given an order.
- **Click a row:** that army is selected exactly as a click on its plate selects it (`MapScreen.select_army`): its card opens at the left
  with every control it has, its province flashes, and the next click on a province is its march. If it was out of view the camera glides
  to it at the zoom you are at; the whole-map view does not move.
- **The selected row opens:** a button for each province it can march to (its neighbours and its King's Roads destinations; hover one and
  the card shows the forecast and odds, as hovering the province does) and a cross for each of its orders.
- **N:** your next army without orders (Shift+N the one before), with the panel open or closed. When none is left the tray's line says so.
- **Esc** closes the selection card first, then the panel. **Rival armies in sight** is a tick box at the foot, off by default.

### What can be done from the view, and what still needs something else

| action | from the panel | how |
|---|---|---|
| find and select any army | yes | click its row, or N |
| march (also along King's Roads) | yes | the selected row's "March to" buttons, with the forecast on hover |
| cancel an army's march, ritual, sally or muster | yes | the cross under its row |
| split, merge, transfer, swap | one more click | the army's card, which the row opened: its Split and Merge buttons |
| cast a ritual, storm, sally | one more click | the same card; a ritual with a target on the map still asks for that click on the map |
| recruit into an army | one more click | the card's Recruit, when the army stands at a fort of yours |
| send several armies at once, "all idle" | no | not built. The card's "bring the others" (`march_stack`) still sends a whole stack after one army |

The order logic is not copied: the row calls `select_army`, `queue_move`, `cancel_order` and `preview_move` on the map screen, the same calls
the board and the tray make. `ArmyCard.order_indexes` and the panel now read one list (`ArmyRoster.order_indexes`).

### Fog and hot seat

The list is read from the board this seat is shown (`MapScreen.board_state`: under fog, the seat's own view) and from this seat's own orders.
The rivals section lists only the armies already on that view, in the words their plates use (a glimpse's "≈20", never the true count). The
panel closes, and its rivals section turns off, when the seat or the session changes, as the lenses do.

### Pictures (`docs/cloud-run-1222-playnotes-shots/`)

| picture | shows | what is still wrong |
|---|---|---|
| `1_map_before_after.jpg` | the same turn before and after: the filled plates and chip, the ring and the tick | on your own land, inside your own red borders, a red plate is clearer than before but still not loud; the marks are small; a folded stack still does not say its size on the map (the panel does) |
| `1_panel_march_from_row.jpg` | 1600x900: the Clans' 5th picked from its row, the pointer on "March to Westwatch", the forecast in its card | the panel covers the map's east edge while it is open; F does not frame the map beside it |
| `1_panel_large_text_rivals.jpg` | Large text (1280x720): the same, the list scrolling, the rivals box ticked | a long army name with a commander is cut with "…" (the hover has it whole) |
| `1_candlewake_large_text.jpg`, `1_crown.jpg` | the other two factions, turn 1 of a game of three | one army each on turn 1: they show the panel fits, not a busy list |

### Still wrong, said plainly

- The 2D map (Settings) has the panel and the keys, but its army badges did not get the fill or the marks.
- The panel is not where the camera frames: with it open, a province at the far east of the whole-map view is under it.
- No multi-select. No "march all idle".
- The marks on the plates are 13 px. They read in the pictures; on a 4K screen at 100% they may want to be bigger. His call after seeing it.
- R and N are new keys. Nothing else on the map used them (the battle viewer uses R and N for itself, and the map's keys are off while it is open).

### To see it

Pull, open any game. Look at the map: your plates are in your colour, with a ring or a tick. Press **R**. Click a row. Press a "March to"
button, or press **N** and keep going until the tray says every army has its orders.
