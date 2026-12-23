# Cloud run 2026-12-22: the interface wears the faction's look (lane FACTION-UI)

Branch `claude/ascendant-factionui-1222`, from `claude/ascendant-harvest-1222` 7f1fe4d. Interface only: no rule, number or default of the game changes.

## HANDOFF (kept current)

- **Head:** the last code commit is 6bc95b5 (the Candlewake's pool only where a run lands), on top of a2bbfe4 (motion for the Crown and the Clans, a pointer per look) and bb2d417 (the director's three fixes to the painted wax); after it only this log and the pictures.
- **Suite:** **2,663 passed, 0 failed (all 244 files)** on 6bc95b5, and the same on a2bbfe4, with `tools/test_parallel.sh` on a clean worktree and nothing else running (this lane now adds 13 tests). On bb2d417 the full run had one failure, `test_plate_anchors` (map name plates, not this lane's), while I was taking pictures on the same machine; it passed twice alone there and passes in this run. Compile check 685 scripts, 0 failed.
- **Where the three looks stand:**
  - **Crown: decided** (Alex): vellum panels, blue plaques.
  - **Clans:** round two plus quiet outlined buttons on a bone card and the pale-on-pale fixes (the director: "exactly right, keep them").
  - **Candlewake: the interface is melting wax, and the wax is painted** (`"melt": true`; `SkinBox._wax_painted`). A Ludo kit of
    painted pieces is placed and stretched per box by the box's own seed, following gravity. Since bb2d417 (the director's three fixes):
    1. **No side rods.** On a panel the top lip spills over each top corner and runs down the side as one tapering piece (the long
       drip whole: fat head on the lip, thin neck, bulb), short on one side (14 to 26% of the height) and long on the other (42 to 62%).
    2. **Most buttons have no foot.** About one button or card in four has a short tapered sag (a third of its width at most, 54 to
       90 px, 12 to 17 px deep) at one end or the middle; the rest have only the thin lip. Any button gives a sag for 0.7 s when let go.
    3. **No flat join.** A run under a panel starts well up inside the curtain and its top fades in over 40% of its length.
    4. **A pool only where a run lands** (6bc95b5): one small pool under a tall panel's longest run, none anywhere else.
    The foot curtain, the faces (smoked wax) and the tags (tallow) are as before. Plain buttons share one
    box from the theme, so the seed is the control drawn on. All of it is outside the rect or within 3 px of its edge: the probe
    still finds no control moved. If a piece is missing (rejected in review), the wax falls back to the plain drawn shape.
  - **Light and motion** as the pass before: a wavering flame and its light on what is chosen or under the pointer; a panel's wax runs
    down into place in 0.65 s when it appears; a button let go swells and recovers in 0.7 s; every 2.6 to 5.2 s a drop swells under
    one panel and falls. All off under the reduced-motion setting.
  - **Motion for the Crown and the Clans (a2bbfe4):** each look names a `motion` and SkinBox draws it on a box's edge, never over
    its words. Crown, "glint": a pale gleam runs once along the top edge of a panel as it opens (0.6 s) and of a button as it is
    let go (0.45 s), and every 1.8 s along the button under the pointer. Clans, "ember": the bottom edge glows like a coal, flaring
    as a panel opens or a button is let go and breathing slowly under the pointer. Off under the reduced-motion setting.
  - **A pointer per look (a2bbfe4):** the ordinary arrow's shape, 32 px, hot spot on its point, in gilt with a navy edge (Crown),
    bone with a blooded point (Clans), tallow with a lit point (Candlewake). Drawn by `tools/art/faction_ui.py`, not generated; set
    when the look is applied and given back to the system on neutral screens. Only the arrow: the other pointer shapes are the system's.
  - **Measured:** the one-panel test scene draws a frame in 16 to 20 ms on this box's software renderer while everything on it is
    redrawn every frame (about 30 frames a second in the capture, 36 frames in 0.9 s: `r6_candlewake_live.gif`). A whole game screen
    here is still about a frame a second, for reasons that are the 3D board's, not the look's.
- **For Alex to look at on a real screen** (none of it can be judged from this box's pictures):
  1. **The wide foot.** The kit is stretched, not nine-sliced: under Settings (1,240 px wide) the foot curtain is smeared sideways. Nine-slicing waits on his say.
  2. **Runs over other panels.** A panel's foot, run and pool hang up to about 75 px under it and are drawn over whatever is below. Drawing them behind other panels waits on his say.
  3. **The pointers in use.** Three 32 px arrows, seen here only as pictures (`r7_pointers_8x.jpg`): size on his desktop, the hot spot, how they sit on the map.
  4. **Frame time on his card.** Measured here only on a software renderer (16 to 20 ms a frame for one panel with everything redrawn). While the pointer rests on a button that button is redrawn every frame in all three looks.
  5. **The motion at speed**, in all three looks, and with Reduced motion ticked (nothing should move). The OpenGL fallback here also renders brighter than a real card.
  6. **The press sounds**, which nobody has heard.
- **For Alex to judge:** the kit is a Review Table batch, `review/candlewake_wax_kit/` (six pieces; four in use: the top lip, the foot curtain, the long drip and the pool. The side run is out of use since bb2d417 and the corner slump was never used). A verdict there installs nothing by itself: `COST.md` in the batch says how to drop a rejected piece.
- **Not done:**
  - **A layer above the Chronicle's list for its cards' wax: not built, and I now think it is not needed.** Under the new rule a
    card has a 3 px lip and, one time in four, a sag of 17 px at most, which hangs in the gap between cards; the list only clips
    the 3 px a lip overhangs at the sides, and whatever is scrolled past its top or bottom (which should be clipped).
  - **Titles off level:** skipped by agreement (it moves a control). **Closing by slumping:** not done (a closed panel is hidden at once).
  - **Battle viewer pictures:** not from this lane (the viewer never draws a frame here after a late save). The integration lane pictured an early battle in all three looks: `docs/cloud-run-1222-play-shots/three_looks_9_battle.jpg` on `claude/ascendant-play-1222`, taken on an earlier head of this branch. My `--battle` tool is still unproven.
- **Unverified:** the painted pieces are stretched, not nine-sliced: on a very wide panel the foot's painted drips smear sideways, and on
  a short plaque it is squashed; I looked at the menu, the province card, the top bar and the test scene, not every panel. One box's wax can lie over the box below (foot and drip together hang at most
  about 60 px under a tall panel, 25 under a short plaque). Nobody has played with it. The pointers have been seen only as pictures: a screenshot does not hold the system's cursor, so nobody has seen one in use, at its size on a real desktop, or on a high-density screen. The Crown's and Clans' motion has been seen only as held frames in the test scene, never at speed and never in a real game. And as before: press sounds unheard, no real
  graphics card, no whole game played in a look.
- **Tools:** `tools/shots/skin_shots.gd --faction=melt_demo` (motion strip, frame time, real-time frames), `--battle` (unproven), the rest as before.

## The three fixes to the painted wax: pictures (files starting `r8_candlewake_`, all taken on 6bc95b5; the `r7_candlewake_` files are the same views one commit earlier, on bb2d417, before the stray pools went)

| pictures | what it shows | what is still wrong |
|---|---|---|
| `r8_candlewake_menu_2x.jpg` | the game menu in a real game, twice life size: a short spill at the top left corner and a long one at the top right, each ending in a bulb; one button of five with a sag at its right end; a run leaving the curtain with a small pool under it | the sag is 14 px deep because the gap between buttons is: it reads as a slump, but a small one. The long spill is a stretched picture and its neck is thin for its length |
| `r8_candlewake_1_map.jpg`, `r8_candlewake_4_menu.jpg` | today / before the fixes (a538750) / now, at play size, with a full-size corner under each | at play size the spills are 11 to 19 px wide: the long one reads, the short one is easy to miss. |
| `r8_candlewake_2_chronicle.jpg`, `_3_report`, `_5_settings` | the same for the other screens | Settings is 1,240 px wide and its foot curtain is smeared sideways (stretched, not nine-sliced: waits for Alex) |

### Motion and pointers (a2bbfe4)

| pictures | what it shows | what is still wrong |
|---|---|---|
| `r7_kingdom_motion_strip.jpg` | the Crown in the test scene, three rows of held frames: the panel opening, the pointer on "Save game", "Quit to title" let go | the gleam is a 3 to 4 px line: it shows on the gold frame and is faint on a blue button's top edge. On the panel it crosses the top of the hanging seal |
| `r7_beasts_motion_strip.jpg` | the Clans, the same three rows | the coal is a 2 px orange line with a little light under it: clear on the panel's foot as it opens, modest on a button |
| `r7_pointers_8x.jpg` | the three pointers at eight times and at life size, on sea blue and on vellum | the Crown's navy edge disappears on the sea (its gold carries it); never seen in use |

## Painted wax: pictures (files starting `r6_`)

| pictures | what it shows | what is still wrong |
|---|---|---|
| `r6_candlewake_panel_2x.jpg` | one panel and three buttons at twice life size: a shaded foot slumping off the panel into a pool, a side run each side, drips, a falling drop; each button under its own lip and foot | retaken on 0fecea0 with the pointer on a button (the flame). The side runs still read as rods laid against the panel more than as wax that ran; the in-game triptychs below were taken one commit earlier, with the smaller flame and thinner drips |
| `r6_candlewake_menu_2x.jpg` | the game menu in a real game, twice life size | the five buttons' wax is similar in weight even though each differs in shape |
| `r6_candlewake_4_menu.jpg`, `r6_candlewake_1_map.jpg` | today / the first melting pass / painted wax, at play size | at play size the foot is the part that reads; the lip and side runs are thin |
| `r6_candlewake_2_chronicle.jpg`, `_3_report`, `_5_settings`, `r6_candlewake_seal.jpg` | the same for the other screens | the Chronicle's cards do not drip (clipped by the list); the seal's plaque has a lip and foot but its lantern is still dark against the sea |
| `r6_candlewake_motion_strip.jpg` | four rows of exact frames from the test scene: opening, flame, press, drop | the press is a swelling of the button's foot, easy to miss (the flame is about 26 px since 0fecea0) |
| `r6_candlewake_live.gif` | 36 frames as this box drew them in real time (0.9 s): the panel melting in with the pointer on a button and a drop starting | 360 px, 128 colours; a GIF, not a video |

## Melting, second pass: pictures (files starting `r5_`; the drawn shape, now the fallback)

| pictures | what it shows | what is still wrong |
|---|---|---|
| `r5_candlewake_panel_2x.jpg` | one panel and three buttons at twice life size: the sagging foot and pool, a long and a short run, the fold at the top corner, a falling drop, the smoked-wax face | the top edge is still nearly straight; the buttons' own wax is thin, so at a glance the buttons are still rectangles with a soft outline |
| `r5_candlewake_motion_strip.jpg` | four rows of frames: opening, the flame on a hovered button, a button recovering from a press, a drop falling | the flame is small (about 14 px); the squash is a few pixels of foot, easy to miss; frames are exact but nobody has seen them at speed |
| `r5_candlewake_card_2x.jpg` | the province card in a real game at twice life size | the toolbar's small buttons each carry their own wax, which is busy |
| `r5_candlewake_1_map.jpg`, `_2_chronicle`, `_3_report`, `_4_menu`, `_5_settings`, `r5_candlewake_seal.jpg` | today / the pass before / now, in a real game | cards inside the scrolling Chronicle list are clipped by the list, so they barely sag; the seal's lantern is still dark against the sea |

## Melting, first pass: pictures (files starting `r4_`; overtaken by the second pass)

Today / round three / melting. OpenGL fallback, brighter than a real card.

| pictures | what it shows | what is still wrong |
|---|---|---|
| `r4_candlewake_4_menu.jpg` | the menu coated in wax: lumpy rim, runs under the panel and under each button, the right foot slumped | the rim on the top and sides is an even band with lumps, more "piped icing" than melted; the foot is where it reads as wax |
| `r4_candlewake_1_map.jpg` | the map with a province card: card, top bar, toolbar buttons and the hint plaque all coated | with every small button coated, the toolbar is busy; the wax under toolbar buttons touches the card below by a few pixels |
| `r4_candlewake_2_chronicle.jpg` | the Chronicle: the column coated and dripping, buttons and tags coated, the chosen tab and sort in flame amber | the cards inside the scrolling list get only a thin coat: the list clips whatever hangs outside them, so they do not drip; no flame sits on the chosen tab (only bordered panels and raised buttons carry one: here that is the end-turn seal) |
| `r4_candlewake_3_report.jpg`, `r4_candlewake_5_settings.jpg` | the report and Settings | Settings' drop-downs each drip onto the row below |
| `r4_candlewake_seal.jpg` | the end-turn seal in its pool, lantern on its corner, a flame on top because it is the chosen (gilt-bordered) control | the lantern is still dark against the sea |
| `r4_candlewake_melt_strip.jpg` | six frames of the menu's foot as it opens: the wax swells and the runs lengthen | slowed eleven times so this box could catch it; in play it takes 0.65 s. The falling drop is not in any picture |

## Round three: pictures (files starting `r3_`; the Candlewake and the Clans' quiet buttons were overtaken by the melting pass)

Today / round two / round three of the same screen. OpenGL fallback: brighter than a real card.

| pictures | what round three shows | what is still wrong |
|---|---|---|
| `r3_candlewake_1_map.jpg`, `_2_chronicle`, `_3_report`, `_4_menu`, `_5_settings`, `r3_candlewake_seal.jpg` | the Candlewake with tallow hanging under panels, cards and buttons, pale tallow tags, amber for selected, iron frame, streaked iron face | under buttons the tallow is 9 px and still reads as a beaded fringe more than as drips; under panels (18 px) it reads as wax. The warm glow is too faint to notice on this renderer. The lantern on the seal is still dark against the sea |
| `r3_beasts_2_chronicle.jpg` and the other four `r3_beasts_*` | the Clans' cards with quiet outlined buttons inside; the wall bar with a dark edge | the filter row above the cards is still seven bone plaques in a row |
| `r3_kingdom_*` (five and the seal) | the Crown, unchanged by round three but for self-drawn marks | as round two |

## For other lanes: how your new panel gets the look

Nothing to call. Any Control that enters the tree is dressed by the `Skin` autoload: a `PanelContainer`, `Panel`, `Button` or boxed `Label`
whose StyleBoxFlat uses `UiPalette.PANEL_BG` / `PANEL_RAISED` / `PANEL_BORDER` / `GILT` (for instance `UiPalette.panel_style()`) is wrapped as
it arrives, and again if you restyle it. A plain `Button`, tooltip, `HSeparator`, slider or drop-down takes the look from the project theme.
Text needs nothing either: a Label or Button whose colour is one of `UiPalette`'s is re-inked if the face under it is light. Three things
do **not** follow by themselves: colours you draw yourself in `_draw` (wrap each in `FactionSkin.ink_here(self, colour)`; a test fails
if a script under `ui/` draws a `UiPalette` text colour without it), a box in a colour that is
not one of the interface's neutrals (it is left alone, and so is the text on it), and a subtree you mark with the meta `skin_off`.

## For Alex (round two)

1. **The Crown is light now: vellum panels, royal blue enamel buttons and cards, gold leaf frames, burnt-gold headings, crimson for
   "selected".** The other way round (a blue field with vellum cards and buttons) is built as a comparison and pictured beside it
   (`r2_kingdom_both_*.jpg`). **My pick: vellum panels.** It is the one that is unmistakably the Crown from a thumbnail; the long text of
   the Chronicle and the report sits on blue cards or reads at 9.4:1 on the vellum. To take the other: copy the `kingdom_blue_field` row of
   `TRIALS` over the `kingdom` row of `LOOKS` in `ui/skin/skin_data.gd`.
2. **The Clans are hide panels with carved bone buttons and cards** (dark ink on bone); **the Candlewake stays all dark**, black iron
   with a lilac-lit frame, so the three differ by value as well as hue: one light sheet, one dark field with light plaques, one black.
3. **Contrast is now "at least 4.5:1 for every text colour on the worst pixel of every face" (3:1 for disabled text), not "at least
   today's".** That is the price of light faces: primary text is 9.4:1 on vellum where today's panel gives 14.4:1, and secondary text
   5.9:1 where today gives 8.7:1. The table below has every pair. **My pick: accept it; nothing is under the usual reading floor.** To go
   back to round one's rule and looks: revert the commit "Faction looks, round two".
4. **Titles are set in a display face per faction** (text of 24 px and up): Cinzel for the Crown, Uncial Antiqua for the Clans, IM Fell
   English SC for the Candlewake, all SIL Open Font License, the licence file beside each (`assets/ui/skin/<faction>/display-OFL.txt`).
   Each line is spaced to be exactly as tall as the game's own, and the probe still finds no control moved. Cinzel and IM Fell SC are
   capitals and small capitals, so titles read in caps. **My pick: keep.** To undo: delete a look's `"font"` entry.
5. **The end-turn seal carries an emblem on its corner** (a crown on a cushion, a painted war drum, an iron lantern) and a trimmed
   frame. It overhangs the seal's top left corner, over the map. To undo: delete a look's `"seal"` entry.
6. **Round two's looks are one commit, not one per faction:** the faces and the inks are one mechanism and all three rows changed with
   it. One faction's look can still be dropped by deleting its row.

## Round two: pictures (`docs/cloud-run-1222-factionui-shots/`, files starting `r2_`)

Today, round one and round two of the same screen side by side, a corner at full size underneath. **OpenGL fallback again: brighter
than a real card.** Round one's shots were taken before round two was built; all three columns are the same seed and turn.

| pictures | what round two shows | what is still wrong |
|---|---|---|
| `r2_kingdom_1_map.jpg`, `_2_chronicle`, `_3_report`, `_4_menu`, `_5_settings` | the Crown: vellum panels inside gold leaf, royal blue enamel buttons and cards with a gilt line and studs, burnt-gold Cinzel headings, crimson for the selected tab, the top bar a trimmed vellum plaque | the frame's corner piece sits close to the first letter of a panel's title (Province, Chronicle); the long report is dark ink on vellum at 9.4:1, lower than today's 14.4:1; the wall bar's pale segments sit on a blue card and are fine here |
| `r2_kingdom_both_*.jpg` (five) | the Crown as built beside the Crown the other way round (blue field, vellum plaques) | the other way round keeps today's light-on-dark long text but reads as "a blue game with cream buttons", less its own; on its vellum cards the faint "Seen abroad" line is only 3.6:1 (it is the game's disabled grey) |
| `r2_beasts_*.jpg` (five) | the Clans: hide panels, carved bone buttons and cards with dark ink, tusk corners, bone accent, Uncial headings | on a bone card the fort's wall bar is drawn pale on pale (a screen's own drawing, not re-inked); bone cards in the Chronicle are bright against the hide and make it the busiest of the three |
| `r2_candlewake_*.jpg` (five) | the Candlewake: black iron, a lilac-lit frame, wax corners, tallow on buttons, IM Fell small-capital headings | the iron texture reads as cobbles when you look closely; it is the least changed from round one, and on this bright renderer still "dark" more than "gloomy" |
| `r2_kingdom_seal.jpg`, `r2_beasts_seal.jpg`, `r2_candlewake_seal.jpg` | the end-turn seal, today / round one / round two, three times life size: a trimmed frame and an emblem on its corner (crown on a cushion, painted war drum, iron lantern) | the picture catches the seal in its dimmed "no orders" state, so the words are fainter than when there are orders; the emblem covers a little map |
| `r2_kingdom_tooltip.jpg`, `r2_beasts_tooltip.jpg`, `r2_candlewake_tooltip.jpg` | a real tooltip (the pointer resting on Recruit), today and round two: framed, on the look's panel face, its text inked for it | the tooltip itself is 28 lines long, which is the game's, not the look's; its first column of letters is 6 px from the frame |


## Round two: readability, every pair

WCAG contrast of each text colour, as the look inks it for that face (the ink in brackets where it differs from the game's own), against
the face's **worst pixel**: the darkest pixel a light face's texture may hold, the lightest a dark face's may. The test measures every
texture against that bound and every ink against it.

| face | kind | worst pixel | primary | secondary | gold | negative | positive | link | disabled | seat 1 | seat 2 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **today's panel** | dark | #1C1B2A | 14.4 | 8.7 | 9.1 | 5.6 | 8.0 | 8.8 | 4.0 | 5.9 | 5.2 |
| **today's raised** | dark | #282740 | 12.2 | 7.4 | 7.8 | 4.8 | 6.8 | 7.5 | 3.4 | 5.1 | 4.4 |
| Crown panel | light | #CDBD96 | 9.4 (#23170C) | 5.9 (#4B3A26) | 4.8 (#6F3D00) | 4.6 (#892D29) | 4.7 (#1A5620) | 4.5 (#235175) | 3.6 (#6A5A42) | 4.6 (#823327) | 4.5 (#2C4994) |
| Crown raised | dark | #152A63 | 11.5 | 7.0 | 7.3 | 4.5 | 6.4 | 7.1 | 3.2 | 4.8 | 4.2 |
| Clans panel | dark | #3B2A1A | 11.6 | 7.0 | 7.4 | 4.5 | 6.5 | 7.1 | 3.3 | 4.8 | 4.2 |
| Clans raised | light | #BFAE87 | 8.0 (#24160C) | 5.1 (#4A3826) | 4.9 (#5F3300) | 4.7 (#752723) | 4.7 (#164A1B) | 4.6 (#1E4564) | 3.6 (#5F5038) | 4.7 (#6F2C21) | 4.6 (#263F7F) |
| Candlewake panel | dark | #26242C | 13.0 | 7.8 | 8.3 | 5.1 | 7.2 | 7.9 | 3.7 | 5.4 | 4.7 |
| Candlewake raised | dark | #2F2C36 | 11.6 | 7.0 | 7.4 | 4.5 | 6.4 | 7.1 | 3.3 | 4.8 | 4.2 |

Seat 2's colour (cobalt, lightened as the game draws it) is 4.4:1 on today's raised panel and 4.2:1 on the three dark raised faces: the
one pair under 4.5, and it was under it before. Disabled text is 3.2 to 3.7.

## Round five: generated art

Six pieces, 6.0 credits (image and cut-out each): the wax kit. Prompts and costs are in `review/candlewake_wax_kit/COST.md`. **25.5 credits in all, of the 400 allowed.**

## Round four: generated art

One asset, 0.5 credits: `candlewake_smokedwax` ("dark smoked candle wax, molten and half set, deep charcoal brown-black with slow soft swirls and folds, glossy soft highlights where it is thick and darker where it has thinned, a few paler tallow veins."), the face of the Candlewake's panels and buttons. **19.5 credits in all, of the 400 allowed.** The wax shape itself is drawn in code.

## Round three: generated art

Two more assets, 1.5 credits: `candlewake_iron` again ("a sheet of black wrought iron stained with soot, with faint vertical streaks where melted wax has run and dried, a few scorch marks and dull grey scuffs, no rivets, no cracks, no pattern.", 0.5; the first read as cobbles) and `candlewake_waxstrip` ("a long straight horizontal strip of pale cream melted candle wax, flat along its top edge, with eight wax drips of different lengths hanging down from it like icicles, evenly spread from the left end to the right end.", 1.0 with its cut-out). **19.0 credits in all three rounds, of the 400 allowed.**

## Round two: generated art

**17.5 credits in all so far (round one 13.0, round two 4.5), of the 400 allowed for round two.** The round-two assets, same two prompt
blocks as round one:

| asset | used for | credits | the asset's line |
|---|---|---|---|
| `kingdom_vellum` | the Crown's panel face | 0.5 | aged cream vellum parchment, warm ivory, with soft mottling, fine fibres and a few faint darker stains, like the page of an illuminated manuscript. |
| `beasts_bone` | the Clans' button and card face | 0.5 | pale carved bone, old ivory, smooth and slightly yellowed, with fine hairline cracks, shallow scratches and worn patches. |
| `candlewake_iron` | the Candlewake's panel face | 0.5 | black wrought iron plate, hammered and pitted, with soot, dull grey scuffs and faint cold bluish highlights on the hammer marks. |
| `kingdom_seal` | the Crown's end-turn emblem | 1.0 | a golden royal crown resting on a small crimson velvet cushion with gold tassels, polished gold with blue gems. |
| `beasts_seal` | the Clans' end-turn emblem | 1.0 | a round war drum of stretched tawny hide with a crimson painted claw mark across it, two bone drumsticks crossed behind it, feathers and fangs tied to its rim. |
| `candlewake_seal` | the Candlewake's end-turn emblem | 1.0 | a black wrought iron hand lantern holding one fat pale tallow candle with a pale lilac flame, melted wax running down over the iron. |

Fonts are not generated: downloaded from fonts.gstatic.com (Google Fonts), licences from the google/fonts repository.

## Round one: its handoff, as it stood

- **Head:** the last code commit is a0d3d87 ("text tags take the face but no edge ornament ... candle-lit"); only this log and the pictures
  come after it.
- **Suite:** **2,657 passed, 0 failed (all 244 files)** on a0d3d87 with `tools/test_parallel.sh` on a clean worktree; the start (7f1fe4d) gave
  2,648 on this box. Compile check: 685 scripts, 0 failed. The first push (89bad39) was also 2,657 green.
- **Done:** one theming layer (`ui/skin/`, the `Skin` autoload), a look for each of the three factions (textures, frames, edges, crest, divider
  ornament, accent colour, press sound), the Settings switch "Faction looks" (on), each faction picker on the new game screen wearing its
  faction's look, tests and a live probe (51 checks), before-and-after pictures of five screens per faction.
- **Not done:** how a panel opens (no per-faction motion), a faction's own words for things (none found in the game to reuse), a cursor,
  fonts, light parchment for the Crown (see For Alex 1), pictures of the battle viewer and the build screen under a look, sliders and the
  open list of a drop-down (still Godot's own grey, as today), frames on the small top-bar plaques (too short to carry corners).
- **Unverified:** the three press sounds have not been heard by anyone (made by filter from the game's own click, checked for length and
  peak only). Nothing was looked at on a real graphics card: every picture is this box's OpenGL fallback, which draws brighter and flatter
  than a real card, so the Candlewake look will be darker on a player's screen than in these pictures. Nobody has played a whole game in a look.
- **Tools:** `tools/ludo/faction_ui.py` (generates the raw art), `tools/art/faction_ui.py` (builds the textures from it), `tools/art/faction_clicks.sh`
  (the press sounds), `tools/shots/skin_shots.sh OUT` then `tools/shots/skin_pairs.py OUT docs/cloud-run-1222-factionui-shots` (the pictures).
- **Traps:** a theme set on the root window does not reach through a CanvasLayer (the menu and the reports live on one), so the look's boxes
  are swapped inside the project theme itself and put back. `tools/test_parallel.sh` reads the tree while it runs: run it on a worktree.

## Round one: For Alex (items 1 and 2 are overtaken by round two)

Each is a choice I made so the work could go on; my pick is built; the last sentence is how to undo it.

1. **The Crown's panels are dark royal-blue leather with gilt, not light parchment.** Every word in the game is drawn in a light colour for
   a dark panel (white, lilac-grey, gold, the seat colours), so a pale parchment panel would need a second set of text colours on every
   screen. I kept all three looks dark and put the Crown's "regal" into the gilt band, the fleur corners, the wax seal and the crown damask.
   **My pick: keep it dark for now; parchment is its own job** (a text palette per look). Nothing to undo.
2. **No face is lighter than today's.** Your rule was that contrast must be at least today's. I made it a rule of the layer: a look can only
   darken a panel or button, and the test measures every texture pixel. The cost is that the textures are subtle: the hide grain and the
   crowns are there, but quiet. **My pick: keep the rule.** To let a look go lighter: the caps are `PANEL_BG`/`PANEL_RAISED` in `tools/art/faction_ui.py`.
3. **The gold of "selected" and "hover" becomes each faction's own accent:** gilt for the Crown, bone for the Clans, pale lilac (their flame)
   for the Candlewake. Gold text stays gold everywhere. **My pick: keep.** To undo: set `"accent"` to `UiPalette.GILT` in `ui/skin/skin_data.gd`.
4. **A small crest hangs on the top edge of the big panels** (a wax seal, a painted boar skull, three candles). It sits under whatever the
   panel holds, so it can never cover a word, but on a panel at the very top of the screen (the Chronicle) it is cut in half.
   **My pick: keep.** To undo: delete the `"crest"` entry of a look in `ui/skin/skin_data.gd`.
5. **Each look has its own button press**, made by filtering the game's own click (higher and ringing, lower and thudding, lower and
   muffled). I cannot hear them. **My pick: listen once; if any grates, turn it off.** To undo: set that look's `"click"` to `""`.
6. **After a game against the computer ends, the look stays yours; after a game for two at one screen ends, the interface goes back to
   today's** (nobody in particular is looking). Behind the handoff cover it is always today's. To change: `GameScreen.skin_faction()`.
7. **The Candlewake's big panels are candle-lit:** clear in the middle and darker toward the edges (a black veil; it can only darken, so
   it cannot cost contrast). It is what makes them gloomy rather than merely black. **My pick: keep.** To undo: delete the `"veil"` entry
   of the Candlewake's row in `ui/skin/skin_data.gd`.
8. **The map itself is untouched**: name plates, army badges and seat colours are the seats', not the faction's, and stay as they are.
9. **The switch is a tick box beside "Interface size" in Settings**, not a row of its own: a new row pushed Settings past the bottom of the
   smallest window (the fit test caught it).
10. **The new game screen stays today's, and each faction picker wears its faction's look** as the preview you asked for.
11. **To take one faction's look out,** delete its row in `ui/skin/skin_data.gd` (one edit, and the tests still pass), or revert its commits ("the Thornmane Clans' look"; "the
    Candlewake's look" with its "tallow runs" and "candle-lit" follow-ups); that faction then plays in today's interface and the tests still pass. The Crown's look is in the layer's own commit: to
    drop it alone, delete its row.

## Round one: pictures

One picture per faction and screen: today's interface on the left, the look on the right, the same game at the same moment (two runs of the
same seed), with one corner at full size underneath. Made by `tools/shots/skin_shots.sh` and `skin_pairs.py`. **All of them are this box's
OpenGL fallback: brighter than a real card. Where darkness matters (the Candlewake) the real thing will be darker than the picture.**

| picture | what it shows | what is still wrong |
|---|---|---|
| `kingdom_1_map.jpg` | the Crown: the province card in royal-blue leather inside a gilt band with fleur corners, a wax seal on its top edge, a gilt stud on the divider; the top bar and the buttons take the blue and a gilt hairline | the crown damask in the leather is almost invisible at this brightness; the fleur corners are 20 px and read as gold-and-blue knots, not fleurs; the top-bar plaques are too short for a frame, so they only change colour |
| `kingdom_2_chronicle.jpg` | the Chronicle column and its cards in the same leather; "selected" still gold | the seal on the Chronicle is cut in half by the top of the screen; the column's frame runs behind the scroll bar on the right |
| `kingdom_3_report.jpg` | the turn report framed and sealed | the strip under it with "Close" is a separate panel and stays unframed, so the frame ends above the button |
| `kingdom_4_menu.jpg` | the game menu: frame, leather, five buttons with gilt hairlines | the menu is narrower than a crest needs (380 px), so no seal; regal mostly by the frame |
| `kingdom_5_settings.jpg` | Settings with the new "Faction looks" tick box beside Interface size | the sliders stay Godot's grey, as today |
| `beasts_1_map.jpg` | the Clans: tawny hide, tusk corners lashed with cord, the painted boar skull, stitched buttons with a dab of war paint, bone instead of gold for "selected" | the skull is 21 px wide and reads as a red-and-white mark until you look closely |
| `beasts_2_chronicle.jpg` | the Chronicle in hide; every card stitched | the stitches and paint dabs on many small chips at once are busy; the hide grain is clearest here |
| `beasts_3_report.jpg` | the turn report in hide | red "negative" text was not on this screen; that pairing (red on brown) is the one to check in play |
| `beasts_4_menu.jpg` | the menu | same as the Crown's: no crest at this width |
| `beasts_5_settings.jpg` | Settings in hide; the drop-downs are stitched too | the open list of a drop-down and the sliders are still Godot's grey |
| `candlewake_1_map.jpg` | the Candlewake: soot-black faces (visibly darker than today's), wax pooled in the corners with a stub of candle, three lilac flames on top, tallow running from the top edge of buttons, a lilac flame on the divider, lilac instead of gold for "selected" | on this renderer it is dark but not yet gloomy against the bright map; the tallow runs are 2 to 5 px and at a glance read as studs on a rail rather than drips |
| `candlewake_2_chronicle.jpg` | the Chronicle in soot | the lilac "selected" border is quieter than today's gold: the chosen sort button stands out less |
| `candlewake_3_report.jpg` | the turn report: the soot's ash flecks show best here, and the panel falls away darker toward its edges (the veil) | the veil is gentle: on this renderer you have to look for it; the "Computer (Normal)" tag is clean now (tags take no tallow) |
| `candlewake_4_menu.jpg` | the menu: wax corners, five buttons with tallow | the corner wax is the best piece of the three looks; the rest of the frame is a plain grey rule |
| `candlewake_5_settings.jpg` | Settings in soot | as the others |
| `candlewake_2_chronicle_1280x720_125pct.jpg`, `candlewake_5_settings_1280x720_125pct.jpg` | the large-text setting (125%) in the smallest supported window (1280x720): every control is where it is today, and Settings still fits with the new tick box | taken before the veil and the tag fix; in the smallest window the frame's bottom band sits over the card's last, already half-cut line of text |
| `setup_0_newgame.jpg` | the new game screen stays today's; each faction picker wears its faction's look (here the Crown's leather and the Candlewake's soot) | the preview is one button wide: enough to tell the looks apart, not to judge them |


## Round one: how it works (still true; round two adds the inks)

- **One data set per faction:** a row in `ui/skin/skin_data.gd` (hue, accent, six texture paths, the press sound). Nothing else knows a faction.
- **One place that applies it:** the `Skin` autoload (`ui/skin/faction_skin.gd`). Every frame it asks the game screen whose look
  (`GameScreen.skin_faction()`, which is `viewer()`); when the answer changes it (a) swaps the project theme's flat boxes for the look's and
  (b) walks the tree and wraps every hand-built panel box where it stands. New controls are wrapped as they enter the tree, and again
  whenever a screen restyles them. When the look goes, every box the screens made is put back, the very same object.
- **No per-screen code.** The game's ~50 files that build panels from `UiPalette` are unchanged. Three lines that read a box back as a
  `StyleBoxFlat` now ask `SkinBox.flat_of()`.
- **What a look may touch:** only the interface's indigo neutrals (panel, raised panel, border and their hover, pressed and disabled
  shades) and gilt borders. Seat colours, state colours, text and every size and margin are left alone. The probe checks that no control
  moves or changes size under any look at 1600x900 and at 1280x720 with the 125% setting.
- **Hot-seat:** the look follows the seat giving orders; the cover between players is today's interface. The look depends on nothing but
  whose turn it is, which the cover has just announced, so it can leak nothing.

## Round one: readability numbers (overtaken: see round two's table)

WCAG contrast of each text colour against the **lightest pixel** of each look's face (the worst case), beside today's flat face.

| face | lightest pixel | primary | secondary | gilt | negative | positive | link | disabled |
|---|---|---|---|---|---|---|---|---|
| **today's panel** | #1C1B2A | 14.4 | 8.7 | 9.1 | 5.6 | 8.0 | 8.8 | 4.0 |
| Crown panel | #101A3A | 14.5 | 8.7 | 9.2 | 5.6 | 8.0 | 8.9 | 4.1 |
| Clans panel | #27190E | 14.5 | 8.7 | 9.2 | 5.6 | 8.0 | 8.8 | 4.1 |
| Candlewake panel | #1E1B22 | 14.4 | 8.7 | 9.2 | 5.6 | 8.0 | 8.8 | 4.1 |
| **today's raised** | #282740 | 12.2 | 7.4 | 7.8 | 4.8 | 6.8 | 7.5 | 3.4 |
| Crown raised | #192751 | 12.3 | 7.4 | 7.8 | 4.8 | 6.8 | 7.5 | 3.5 |
| Clans raised | #382516 | 12.3 | 7.4 | 7.8 | 4.8 | 6.8 | 7.5 | 3.5 |
| Candlewake raised | #2C2731 | 12.4 | 7.5 | 7.9 | 4.8 | 6.9 | 7.6 | 3.5 |

Against the *average* pixel the Crown's panel gives primary text 15.6:1, the Clans' 15.7:1 and the Candlewake's 16.6:1 (today 14.4:1).
What the numbers do not say: red "negative" text on the Clans' brown hide has the same contrast ratio as today but less difference of hue;
it still reads in the pictures, but it is the pairing to look at first. The ornaments (frame, edges, crest) are bright, and sit in the
panels' margins under the content, never under a line of text; the Candlewake's tallow runs reach 5 px down from a button's top edge.

## Round one: cost of the layer

Measured headless on this box with a game screen of 1,054 controls: putting a look on or taking it off takes 12 to 55 ms (once per change of
seat); the per-frame check is under a microsecond; a panel entering the tree costs about 50 microseconds instead of 18. Drawing cost on a
real card was not measured (one extra textured quad per panel face, one nine-patch per big panel).

## Generated art (Ludo): every asset, its prompt and cost

**13.0 credits of the 150 allowed, 26 charged calls** (15 images at 0.5, 11 background removals at 0.5). Raws are in `assets/ui/skin/_src/` (not imported by Godot), the batch in
`tools/ludo/batches/asc-factionui-1222.json`, the ledger in `assets/ui/skin/_src/ledger.json`. Every prompt was the block below plus the asset's own line.

- Block T (textures, type `texture`, style Hand-Painted): "Hand-painted game texture, seamless and tileable, seen flat from straight above, filling the whole image edge to edge, even flat lighting with no vignette and no border, low contrast, no objects, no text. Material: "
- Block O (ornaments, type `ui_asset`, style Cel-Shaded, background removed): "Cel-shaded game interface ornament of high fantasy: thick clean dark outline, flat saturated colours with one hard shadow tone and one highlight tone, simple bold shapes, seen flat from the front, single object centred with wide empty margin on every side, plain flat mid-grey background, no text. Object: "

| asset | used for | credits | the asset's line |
|---|---|---|---|
| `kingdom_tile` v1 | panel and button faces | 0.5 | deep royal blue tooled leather, embossed with a faint repeating damask of small crowns and fleurs, fine leather grain, slightly worn. |
| `beasts_tile` v1 | panel and button faces | 0.5 | stretched tawny-brown animal hide, rawhide with short coarse hair grain, faint old scars and a few darker patches, natural and rough. |
| `candlewake_tile` v1 (replaced) | not used: came out as brown wood | 0.5 | soot-blackened old wood smeared with charcoal, with thin runs and spatters of pale melted tallow wax, grimy and gloomy. |
| `candlewake_tile` v2 | panel and button faces | 0.5 | matt black soot and charcoal ash on a scorched surface, dull grey-black with faint paler grey smudges and thin streaks of dried pale candle wax, grimy, gloomy, very dark. |
| `kingdom_corner` v1 | the frame's four corners | 1.0 | a gilt gold filigree corner bracket for the top-left corner of a picture frame, an L-shape with two straight arms meeting at a small fleur-de-lis, polished gold with royal blue enamel insets. |
| `kingdom_crest` v1 | the crest on big panels | 1.0 | a round crimson wax seal stamped with a simple crown, with two short royal-blue ribbon tails hanging below it and a thin gold rim. |
| `kingdom_knot` v1 | the divider's ornament | 1.0 | a small gold diamond-shaped stud with a tiny sun engraved in its middle and a blue gem. |
| `beasts_corner` v1 (replaced) | not used: a plain bar, no lashing or wax | 1.0 | a corner bracket for the top-left corner of a frame made of two straight pale bones meeting at a right angle, an L-shape, lashed together at the corner with dark leather cord and one curved fang, a smear of crimson war paint. |
| `beasts_corner` v2 | the frame's four corners | 1.0 | the top-left corner of a rough frame: one big curved ivory boar tusk bent in an L-shape around the corner, bound at the bend with thick dark leather cord wrapped several times, with a dab of crimson war paint and a small tuft of moss on the binding. |
| `beasts_crest` v1 | the crest on big panels | 1.0 | a horned boar skull totem seen from the front, pale bone with long curved tusks, three crimson war paint stripes across the brow, a sprig of moss and two feathers tied below it with leather cord. |
| `beasts_knot` v1 | the divider's ornament | 1.0 | two small curved fangs crossed and tied in the middle with crimson cord. |
| `candlewake_corner` v1 (replaced) | not used: a plain bar, no lashing or wax | 1.0 | a corner bracket for the top-left corner of a frame made of blackened wrought iron, an L-shape with two straight arms, with pale melted candle wax pooled on it and dripping down in a few long runs. |
| `candlewake_corner` v2 | the frame's four corners | 1.0 | the top-left corner of a frame thickly covered in pale cream melted candle wax: an L-shape of pooled wax with five or six long wax drips hanging down from it, a tiny stub of candle with a pale lilac flame sitting right at the corner. |
| `candlewake_crest` v1 | the crest on big panels | 1.0 | three stubby pale tallow candles of different heights standing in one pool of melted wax, each burning with a small pale lilac flame, wax dripping down their sides. |
| `candlewake_knot` v1 | the divider's ornament | 1.0 | one small pale lilac candle flame with a short black wick, a teardrop shape. |

Made without Ludo: the frames' rules and the button edges (drawn by `tools/art/faction_ui.py`), the dark tiles' tinting and seam blending
(same tool), and the three press sounds (`tools/art/faction_clicks.sh`, from `assets/audio/sfx/ui_click.wav`).

## What the Clans' look is drawn from

`design/STYLE_BIBLE.md` 1.3 and 8.7 give the Thornmane Clans four materials: tawny fur, bone, moss green, crimson war paint; their units are
tuskers (boar-headed, long curved tusks), fangthrowers and a war bear. So: tawny hide for the faces, sinew stitches for button edges, tusks
lashed with cord for the corners, a painted boar skull with a sprig of moss for the crest, crossed fangs on the dividers, bone for the
accent, a dab of crimson in two corners of each button. Nothing was invented against the bible.
