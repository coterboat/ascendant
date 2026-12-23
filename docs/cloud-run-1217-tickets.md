# Cloud run 2026-12-17, the tickets lane

Branch `claude/ascendant-tickets-1217`, from `main` b96837c. Newest entry last. Linux container, 4 cores, no GPU (llvmpipe), Godot
4.5.1. The tickets are `docs/tickets-1210/`; one commit a ticket so any can be dropped. Pictures: `docs/cloud-run-1217-shots/`
(`<ticket>_<scene>_<before|after>_<100|125>.jpg`, made by `tools/shots/ticket_shots.gd`).

## HANDOFF (12-17, kept current; last edit about 09:30Z)

Branch `claude/ascendant-tickets-1217`. One commit a ticket; the log's order is the order of work. **Full suite on head aac797e (10:41-11:35Z, headless, nothing edited while it ran): 2548 passed, 0 failed, 0 SCRIPT ERROR lines.** (The run before it,
on 2edd062: 2546 passed, 1 failed, the fog-guard miss fixed in f6915c0.) Compile check 644 scripts, 0 failed.

| ticket | state | commit |
|---|---|---|
| 01 stable order numbers | done, pictures looked at (100%, 125%) | 06d762f, abaebe4 |
| 09 byte gate depth | done: fixture re-recorded (2 of 72 games had moved), the suite replays all 12 turns | 3e9a281 |
| 08 Noonfork board size | done: a board size per map, Noonfork a near-round wheel | 6451b1b, b16deb9 |
| 05 "More" over the last line | done: "More" now sits in the card's header row | cbae1ee |
| 07 danger line | done: short line, kinds on the hover (12 lines to 6 in the worst case) | 1b10f18 |
| 16 strength at a glance | done: plate counts = card, hover has strength, odds marks on rival plates | c6699bd |
| 10 tray at 125% | done (earlier session) | 1c09501 |
| 06 playback | cap already in (4 s Movement); built the other half: offer to skip after 3 skips | b6760a5 |
| 02 rally point | the ticket's small first step built ("Repeat last turn's recruits"); the full rally NOT built (For Alex 6) | ab2fe20 |
| 15 rule question | already ruled and built 12-11; options page + numbers written earlier | 400ba25 |
| newcomer round 16 | done: `docs/newcomer/round16.md` (18 turns, lost on 18, no crash); small fix: the repeat button moved above the recruit rows | 7833a80 |

**Next steps if this session stops:** (1) the full suite once more on the head (last full run: 2546/1, the one failure fixed; later changes: the repeat button's place, docs);
(2) round 16's proposed tickets (`docs/newcomer/round16.md`); (3) the full rally point of ticket 02 if Alex says yes.

**Box gotchas** (this box, Godot 4.5.1 at /opt/godot): `xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . --script
res://tools/shots/ticket_shots.gd -- --scene=NN --scale=1.0|1.25 --out=DIR --tag=after`; pictures take 1-3 min each. Never edit while a full suite
runs (the runner loads each test file when it reaches it). A new `class_name` needs `godot --headless --import` before compile_check sees it.
A test that calls `Board3D.use_map` starts a land bake and hangs headless: set `Board3D.active_map` instead. `tests/plate_anchor_probe.gd` is
flaky on the Twin Isle about 1 run in 8 on an untouched main (seen 1 in 8 here, same line), not from these changes.

## For Alex (calls made for you tonight; change any)

1. **Answered 12-22: amend.** Alex chose to amend the spec; §3.4 now says the numbers stay (the director edited `design/UX_WAR_TABLE.md` on his word). What follows is the question as it was asked. **Ticket 01 changes the approved spec.** UX_WAR_TABLE §3.4 says order numbers "re-flow when a placed order is cancelled". They now
   stay for the turn. I did not edit `design/` (the rule): §3.4's two lines on re-flow need your amendment, or drop commit 06d762f.
   Two small calls inside it: (a) a cancelled LAST order leaves no gap (the next order takes its number); a number cancelled in the
   middle is never handed out again that turn. (b) A road move sent another way ("Change route") keeps its number.
2. **Ticket 09: I re-recorded the byte-gate fixture** (3e9a281), 2 of 72 games, with the note naming why: they moved with the relief rule you
   ruled on 12-11 (32ed9d9; the commit before it matches all 72). The suite now replays all 12 recorded turns (about +1.5 min), and a test keeps
   the two equal. The earlier session had left it stale on purpose (8 turns); I chose to re-record because the change was yours and meant.
3. **Ticket 15 wants one word from you:** "keep as is" (the options page's recommendation), or B/C/D. `docs/tickets-1210/15-options.md`.
   The ticket text is from 12-10; since the 12-11 ruling an arriving army already fights beside the garrison. `design/M3C_SIEGES.md` §3.1,
   §3.6, §3.9 still describe the old relief rule (not edited: yours).
4. **Ticket 10:** while the tray's list of orders in words is on offer, a token's own tooltip is off; the list's lines carry it.
5. **Ticket 05: "More" is in the card's header row**, not under the text. I first built a strip under the scroll and a tab hanging off the
   card's edge; the strip cost a line at 125% and pushed the Fort line out of view (the "facts in view" test), the tab outside the card
   broke the "no empty HUD takes the mouse" rule. The header row costs nothing and never moves. The Neighbors line stays (dropping it did
   not help: it is below the fort block). Say if you would rather have the strip and drop a fact.
6. **Ticket 02: only the small first step is built** ("Repeat last turn's recruits"). The full rally point (an army chosen as the destination
   of a fort's recruits, who march to it and merge) is a new order type that changes the order format, the record and the M2 recruit design.
   The sketch I would build with your yes: a `RallyOrder(fort, army)` stored with the turn's orders (nothing new in the game state: the
   standing rally is the last such order in the record); after each recruitment, a new recruit army at a fort with a rally gets an
   ordinary march order each turn toward the rally army's place (shown as a normal order in the tray, cancellable), and a merge order
   on arrival; the dashed line from fort to army is drawn from the same orders. No existing record moves (nothing uses it until
   ordered). I did not build it unasked at night: it touches M2 and the record format.
7. **Ticket 16: the odds marks use 24 test battles each**, the same as a march's forecast, so a mark never disagrees with the hover. They are
   worked off one a frame (selecting an army never stalls). Plates now count fighters (units and the commander) like the card, so a
   plate can read 1 higher than before where an army has a commander.
8. **Ticket 06: the Movement cap you asked for (about 8 s) is already in, at 4 s** (round 5); measured on four seeded games the first Movement
   phase is 4.0 s with 9 armies marching and the longest whole playback 10.8 s. The other half is built: after three skipped playbacks the
   game offers (once, ever) "Skip them", and Settings > Turn playback has a "Skip it" box to undo it. Not measured: a 10+ army late turn of
   three seats. Say if you want the whole playback capped as well.
9. **Ticket 08:** Noonfork's wheel is 375 wide by 345 high on a 790 x 625 board (a hair wide, not a perfect circle: a perfect one crowded
   the provinces and one army plate stood over its neighbour's land); the capitals are 611, 650 and 611 units apart (it was 624 and 860).
   The two-seat Twin Isle is byte for byte as before.
10. **Ticket 07:** the worst case (a ruler's army in its capital, stormed) is 6 lines, not 1-2, because rounds 5 and 7 asked for the capital's
    stake and the ruler's cost on that line; an ordinary danger is 2-3 lines. The kinds and every reason are on the hover.

## Baseline (main b96837c)

- import: clean. `tools/compile_check.gd`: 636 scripts, 0 failed (1 min 45 s).
- full suite (`tests/runner.gd`, headless, 24 min): **2520 passed, 0 failed**. How that is counted: the run itself printed 2510 passed, 10
  failed, and all 10 were in `test_order_tray.gd` and `test_plan_page.gd`, which I was editing for ticket 01 while the run reached them
  (my mistake: the runner loads each file when it gets to it). Those two files, run on an untouched checkout of main: 43 passed, 0 failed.
  4 `SCRIPT ERROR` lines in the log, none failing a test.
- screenshot walk: the ticket scenes below, on main, are the "before" pictures.

## Ticket 01: order numbers stay for the turn

**What changed.** An order gets its number when it is given and keeps it until the turn resolves. Cancel order 2 of four and the others
are still 1, 3 and 4, on the board, in the tray, on the order's card and in the Chronicle's Plan; the tray shows a small hollow "2" where
the cancelled order was, and its hover says why. The rules side is `OrderBook` (number_of, number_gaps, keep_number): pure, not saved,
never read by the resolver (a test pins that the saved form of the orders is the same with or without gaps). Every sentence that said
"the orders after it move up" now says the numbers stay (token, cross, order card, tray tooltip, the board's legend).
**The plates.** The ticket also asks that no army plate moves when orders change. That was already built on 12-11 (ticket 17: a group
of plates is held where it stood after an order). Checked in the pictures: `01_four_after_100` against `01_hover_after_100`, the
"Ruler +4" plate at Stonegate and every other plate stand on the same pixels after the cancel. Nothing new was built for it.
**Proof.** New `tests/test_stable_order_numbers.gd` (6 tests: the ticket's own case, the next number after a cancel, realm orders, an
order removed by a re-check, two hotseat seats and the next turn, the record). 11 older tests that pinned the re-flow were changed to the
new rule (`test_order_tray.gd`, `tray_probe.gd` at all three sizes on both boards, `test_plan_page.gd`, `test_board3d.gd`). Focused
run: 97 passed, 0 failed. Pictures: before `01_cancelled_before_100` (three orders renumbered 1-2-3), after `01_hover_after_100` and
`01_hover_after_125` (1, gap, 3, 4).
**Not verified.** The 125% picture's hover did not show its tooltip (my script's pointer, not the game: the same hover shows at 100%).

## Ticket 10: the tray's orders in words (125%, nine or more orders)

**What changed.** Where the tray has cut its tokens' words (short words, number and icon, or "+N more"), resting the pointer on the tray
opens a list just above it: every order, one line each, its number and its own sentence ("The Clans' 5th (8 War Bears, ...) moves from
..."), the same words as the Chronicle's Plan. A click on a line does what a click on its token does: the map goes to the order's place
and its card opens. A long sentence ends in "…" and the line's hover has the whole of it with the forecast (the token's tooltip). A run
of the same recruit is one line, as it is one token; a cancelled number (ticket 01) is a quiet line. The list closes 0.3 s after the
pointer leaves the tray and the list. With room for every token's words the tray is as before (each token's own hover). In-game
explanation: the list's own first line, and the tray's tooltip now says the list exists.
**A call.** While the list is on offer the tokens' own tooltips are off (at first both opened and the tooltip covered the list:
picture history in the scratch folder). The forecast is still one hover away, on the list's line.
**Proof.** New `tests/test_tray_words_list.gd` (6 tests). `tests/tray_probe.gd` gained the live half at the three sizes on both boards:
real pointer rest opens it exactly when words are cut, it is inside the window and above the tray, a line for every order, the pointer
can cross onto a line, a real click opens that order's card, leaving closes it. Focused run (`test_tray_words,test_order_tray,
test_table_hud`): 69 passed, 0 failed. Pictures: `10_hover_before_125` (one token's tooltip), `10_hover_after_125`, `10_hover_after_100`
(12 orders, the list).
**Not verified.** "The map frames it" is checked as "the order's card opens in order mode" (the existing show_order path, which focuses
the place); I did not measure the camera's end position. Also noted, not fixed: ticket 01 follow-up abaebe4 (a test I missed that still
read the old numbering sentence).

## Ticket 09: the byte gate replays all 12 turns, and the fixture is re-recorded

(The earlier session's helper had built a variant that replays 8 turns, with a slow-probes switch, and left the fixture alone; its
9807fad is in history and 3e9a281 supersedes it: the file holds 12.)
**Found.** The full gate (`tools/cw0_gate.gd`) failed 5 lines on main: `none_sieges_crown_first` from turn 10 and `magic_sieges_clans_first`
on turn 12. Bisected: the commit before 32ed9d9 (the 12-11 relief rule) matches all 72 games; 32ed9d9 moves exactly those two. The suite
replayed 3 turns, so the 12-11 note "no two-seat record moved" was read off a replay that could not see it.
**Changed.** Re-recorded with `--note` (2 of 72 entries moved, the tool lists them); `PLAYED_TURNS` is 12 and `test_the_suite_replays_every_recorded_turn`
keeps it equal to the fixture's length, so the next late move shows up in the suite. Cost: about +1.5 min (the test file takes about 2 min).
**Not done.** No CI job: the repo has no test workflow (`.github/workflows/main-push.yml` only wakes the director), so none was invented.

## Ticket 15: the options, measured (nothing built here; the rule was already ruled and built on 12-11)

Built by the same helper (400ba25). `docs/tickets-1210/15-options.md` is the page; `tools/balance/own_fort_arrival.gd` made its numbers.
**The finding that matters.** The ticket text is from 12-10; the 12-11 relief rule already changed the case players lost armies to. Today
an army marching into its own fort with a garrison inside fights beside the whole garrison (in the open, the garrison with +2 cover).
**Numbers** (51,840 staged games, real battles, 60 seeds a cell): with a garrison the fort is held 84% today (25% under the old
"alone" rule); "goes inside, rival storms" 94%; "goes inside, rival waits for the breach" 86%; "held back, relieve next turn" 84%.
With nobody inside: 25% today, 48% if it got inside and was stormed. In 60 computer games (1,391 turns): 12 such battles with a
garrison, 5 reliefs, 1 at an empty fort.
**Recommendation (first on the page).** Keep the 12-11 rule, build nothing more: going inside is worth about 2 points unless the rival
storms, and would move the records again. The empty-fort gap is rare.
**Not measured.** People; the computer's play under another rule; whole-game balance or length; rulers, commanders, engines, magic, the
Candlewake, three seats. `design/M3C_SIEGES.md` §3.1, §3.6, §3.9 still describe the old relief rule (not edited: yours).

## Ticket 08: a board size per map (Noonfork a near-round wheel)

**What changed.** `MapRegistry.board_size(map)`: the Twin Isle keeps 1000 x 600 (layout, land and bytes untouched); Noonfork has its own
790 x 625 and a wheel 375 across by 345 up (it was an ellipse 497 by 302 on 1000 x 600, so the three capitals were 624 and 860 units apart on
screen; now 611, 650 and 611). The 2D map fits its canvas to the active map's board (`MapLayout.board_size`), the 3D camera frames
`Board3D.land()` (the board and a margin; it was a constant), and the Blood Moon hangs over the board's middle. The lower capitals' land used to
be cut flat by the baked terrain rect (y 700); the wheel sits higher now so it ends inside. Provinces are at least 115 apart.
**Why not a perfect circle.** The first try (circle, radius 345) crowded the provinces: the plate-anchor probe then put a plate's foot over a
neighbour's land at two places. A hair wide (375 x 345) with the L/R provinces 16 degrees off the axis passes it (and `test_maps`).
**Proof.** New tests in `test_maps.gd` (each map has its own board and the old one keeps its size; the wheel's capitals and thirds); `test_maps` 17/0,
`test_plate_anchors`, `test_breakdown`, `test_screens_fit`, `test_cw_complete`, `test_round8_fixes`, `test_board3d` pass; the plate-anchor probe
passes on Noonfork on every run (see the flake note in the HANDOFF). Pictures `08_board_before_100`, `08_board_after_100`, `08_board_after_125`,
all looked at.
**Not verified.** Other maps' preview in the new game screen (it draws the same board; not looked at); a camera tour of the 3D board at the
corners on Noonfork.

## Ticket 05: "More" over a card's last line

**What changed.** The selection card's "▾ More" moved from the bottom corner (over the last line) to the card's header row, between the
title and the close button. It takes no room from the text, covers none of it, and does not move as the card scrolls. The fade over the last few pixels
stays (shorter, 16 px). The other scrolls (build screen, research, cast dialog) keep their corner cue. `ScrollMore.frame` takes an optional host.
**Tried first, dropped** (For Alex 5): a strip under the scroll (cost a line: at 125% the Fort line fell out of view, and squeezing the card
to get it back was not enough), and a tab hanging off the card's bottom edge (the "no empty HUD takes the mouse" test: it was a piece outside any
rectangle). The ticket's own pick (drop the Neighbors line) would not have helped: Neighbors is below the fort block.
**Proof.** `test_table_geometry` (now checks More is in the header, above the scroll, inside the card, and covers no line), new
`test_more_is_in_the_header_row_not_over_the_last_line`; `test_selection_cards`, `test_screens_fit`, `test_order_status` pass (77/0). Pictures
`05_province_before_125` (More over "Recruits: 8 a turn"), `05_province_after_100/125`, `05_army_after_100`, all looked at.

## Ticket 07: the ruler card's danger line

**What changed.** `Forecast.dangers` also returns `text_short` (who_short "the Clans' ~32 at Westwatch", the verdict in the one format without the
reasons, no unit kinds). The army card's line uses it; the hover keeps every danger's full text (kinds, reasons, the stake). A ruler's army at its
capital, stormed by a mixed stack of 32: about 12 lines before, 6 after (picture `07_danger_before_100` / `07_danger_after_100`); the capital's
stake and the ruler's cost stay as a sentence each (newcomer rounds 5 and 7 asked for them: For Alex 10). Chronicle notices, the war horn and the
fort panel keep their full text.
**Proof.** New `test_the_danger_line_is_short_and_the_kinds_are_on_its_hover`; three older checks now read the short line and the full hover
(`test_r10_fixes`: the same verdict; `test_losing_clarity`: the hover has the lead's whole warning). Focused run (odds_agree, losing_clarity, r10,
fort_panel, newcomer7_foe, forecast, war_horn, chronicle, fog_forecast): 122/0, compile 640/0.

## Ticket 16: strength at a glance

**What changed.** (c) A plate counts what the card counts: fighters (units and the commander). (a) Every army plate's hover opens with "Fighters: 37 ·
rough strength 598", the card's own two numbers ("≈" for a glimpse or a ghost). (b) With one of your armies selected, each rival army in clear sight
wears ✓ (likely win), = (close) or ✕ (likely loss) on its plate: the march forecast's own test battles (24), worked off one a frame, kept for the
turn, the verdict in words on the plate's hover. Shapes as well as colour. None under a glimpse, a ghost, a ruler's stand-in or on your own armies
(no honest odds); fog stays.
**Proof.** New `tests/test_strength_at_a_glance.gd` (4: plate = card count; hover numbers = the rival card's numbers; the marks match
`Forecast.battle_odds`, are kept and not queued again; own armies never marked); two `test_fog_board` plate-count checks now count fighters.
Focused run (glance, fog_board, plate_labels, board3d, map_screen, selection_cards, pointer_pick, newcomer6_teach, order tray/numbers): 177/0.
Pictures `16_odds_before_100`, `16_odds_after_100/125` (a 30 stack ✕, a 5 stack ✓, a lone one ✓).
**Cost.** One rival's 24 test battles took 286 ms on this box (a 40-stack against the starting army, headless, with a newcomer game running): so a
selection with ten rivals in clear sight is about 3 s of marks arriving one a frame, each frame a 0.3 s hitch; fewer test battles (the danger's 6) would be 4x cheaper but
could disagree with the march forecast's verdict. **Not verified.** The hover text in a picture (tests only).

## Ticket 06: the playback

**Measured.** The Movement cap the ticket asks for is in since round 5 (`Armies.MOVE_CAP`, 4 s at 1x; `test_armies3d` pins it). Four seeded
two-player games, every turn: the first Movement phase is 4.0 s with 9 armies marching and the longest whole playback 10.8 s (its battles, one
after another). Not measured: a 10+ army late turn of three seats.
**What changed.** The other half: after three skipped playbacks running (a click or Space) one notice offers "Skip them" (once, ever; a watched turn
restarts the count). The setting is remembered (`skip_playback`), makes a resolved turn go straight to its report, and Watch this turn again still plays
a turn. Settings > Turn playback > "Skip it" undoes it.
**Proof.** New `tests/test_skip_playback_offer.gd` (4), `test_settings`, `test_screens_fit` (the box shares the speed's row: a row of its own overflowed 1280 x 720),
`test_game`, `test_turn_flow` pass (65/0). Pictures `06_offer_after_125`, `06_settings_after_125`.
**Not verified.** A real playback skipped three times in the window (the counting is tested through `note_playback`; the board's signal is one line).

## Ticket 02: "Repeat last turn's recruits" (the full rally point is not built)

**What changed.** When the last resolved turn recruited at this place, a button under the recruit rows (never above: a row must not move) says "Repeat
last turn: 3 Spearmen and 2 Crossbowmen" and queues the same again, unit type by unit type, each checked as a click on its row would be (gold and the
fort's limit still apply), as ordinary recruit orders cancellable in the tray. It is there for the whole turn and greys once recruits are ordered here.
`RecruitRepeat` (pure) reads the session's history.
**Not built.** The rally point: For Alex 6 has the design and why I stopped.
**Proof.** New `tests/test_repeat_recruits.gd` (2); `test_recruit_quantity`, `test_cw2_recruit`, `test_selection_cards`, `test_table_geometry`, `test_order_status` pass
(74/0). Picture `02_panel_after_100` (looked at).
