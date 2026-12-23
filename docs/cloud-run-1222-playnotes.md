# Cloud run 2026-12-22: the owner's notes while he plays

Branch `claude/ascendant-playnotes-1222`, from `claude/ascendant-harvest-1222` a52f85e (the build Alex is playing). One run of commits per
note, each built and tested on Godot 4.5.1 and pushed before the next is started. No rule, number, default or computer-play change.

## HANDOFF (kept current)

- **Done:** note 1, the army view (below).
- **Next:** the next note from the director, in arrival order.
- **Suite:** `tools/test_parallel.sh`; a52f85e was 2650 passed, 0 failed in 243 files. Note 1 adds `tests/test_army_view.gd` (17 tests).
- **Pictures:** `tools/shots/playnotes_shots.gd` (scene `n1`; `--scale=1.25` is Large text, `--seat=candlewake` a new game from that seat).
  The cloud's software renderer is brighter than a real card, and its trees are white dots.
- **Traps:** the looks lane (`claude/ascendant-factionui-1222`) is changing theme and panel styling. This lane takes every colour and frame
  from `UiPalette` and `TableHud.plaque_style` and edits neither. It does touch `ui/table_layout.gd` (one new floating piece) and
  `world3d/board_overlay.gd` (the army plates); if that lane restyles the army plates, the fill in `_build_army_plates` is the line to merge by hand.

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
