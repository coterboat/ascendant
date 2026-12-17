# Cloud run 2026-12-17, the tickets lane

Branch `claude/ascendant-tickets-1217`, from `main` b96837c. Newest entry last. Linux container, 4 cores, no GPU (llvmpipe), Godot
4.5.1. The tickets are `docs/tickets-1210/`; one commit a ticket so any can be dropped. Pictures: `docs/cloud-run-1217-shots/`
(`<ticket>_<scene>_<before|after>_<100|125>.jpg`, made by `tools/shots/ticket_shots.gd`).

## For Alex (calls made for you tonight; change any)

1. **Ticket 01 changes the approved spec.** UX_WAR_TABLE §3.4 says order numbers "re-flow when a placed order is cancelled". They now
   stay for the turn. I did not edit `design/` (the rule): §3.4's two lines on re-flow need your amendment, or drop the commit.
2. **Ticket 01, two small calls.** (a) A cancelled LAST order leaves no gap: the next order takes its number (a slip put right reads as
   the same order). A number cancelled in the middle is never handed out again that turn. (b) A road move sent another way ("Change
   route") keeps its number; it used to go to the end and take a new one.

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
