# Cloud run 2026-12-17, the tickets lane

Branch `claude/ascendant-tickets-1217`, from `main` b96837c. Newest entry last. Linux container, 4 cores, no GPU (llvmpipe), Godot
4.5.1. The tickets are `docs/tickets-1210/`; one commit a ticket so any can be dropped. Pictures: `docs/cloud-run-1217-shots/`
(`<ticket>_<scene>_<before|after>_<100|125>.jpg`, made by `tools/shots/ticket_shots.gd`).

## HANDOFF (12-17, about 05:50Z: this session was told to stop; a successor session owns the branch)

**State of each ticket on this branch**

| ticket | state | commits |
|---|---|---|
| 01 stable order numbers | done, pushed, pictures looked at (100%, 125%) | 06d762f, follow-up test abaebe4 |
| 10 tray at 125% | done, pushed, pictures looked at (100%, 125%) | 1c09501 |
| 09 byte gate depth | done twice: the successor's 3e9a281 (12 turns, fixture re-recorded) is what the test file holds after the merge; my helper's 9807fad (8 turns, slow-probe switch) is in history and superseded. Its documentation lines in `docs/tickets-1210/09-byte-gate-depth.md` may still say 8: check | 3e9a281 (kept), 9807fad (superseded) |
| 15 rule question | options page written and measured, nothing built | 400ba25 |
| 02, 05, 06, 07, 08, 16 | NOT started | none |
| newcomer round 16 | NOT started | none |

**In flight:** nothing. No uncommitted work. No agents running.

**Next steps, in the order I would take them**
1. 05 ("More" over a card's last line): the "before" is already visible in `01_hover_after_125.jpg` (More over "Vision: In clear
   sight"). Small.
2. 07 (the ruler card's danger line), 16 (strength comparison): both on the army card; do them together, commit apart.
3. 06 (Movement playback cap of 8 s, and "remember skip" after three skips).
4. 02 (rally point): the big one, a new order type (M2). The ticket's smaller step, "Repeat last turn's recruits", is a fair first commit.
5. 08 (a board size per map, Noonfork square-ish).
6. The full suite, then newcomer round 16 (`tools/qa/play/`), `docs/newcomer/round16.md`.

**Box gotchas**
- Do not edit files while a full suite runs: the runner loads each test file when it reaches it. My baseline printed 10 false failures
  that way (see Baseline).
- `tools/shots/ticket_shots.gd` makes the before/after pictures (`--scene=01|10 --scale=1.0|1.25 --out=DIR --tag=after`), under
  `xvfb-run -a -s "-screen 0 1600x900x24" godot451 --rendering-driver opengl3`. For "before", run the same script in a worktree of main.
  Add a `_scene_NN` function per ticket. A pushed mouse motion is in logical coordinates (do not multiply by the scale).
- A token tooltip opens 0.5 s after the pointer rests: anything else that opens on hover must silence it (ticket 10 does).
- Changing a sentence players read usually breaks a `contains("...")` in a test file you did not think of: grep tests/ for the old words
  (ticket 01 missed `test_table_hud.gd`).
- About one minute per windowed shot run, 2 minutes for compile_check, 24 minutes for the suite, on 4 cores.

**Not verified on the merged head (04498e7 and after)**
- The full suite has not been run since the baseline. Focused runs only (listed under each ticket; the merged head's focused run is the
  last line of this section).
- Ticket 10: the camera's end position after a click on a line (only "the order's card opened").
- Ticket 01 at 125%: the gap's tooltip was not captured in a picture (it shows at 100%).
- Ticket 15's numbers were produced by the helper agent; I read its page and commit, I did not re-run its 51,840 games.

- Focused run on the merged head (test_stable_order, test_tray_words, test_order_tray, test_table_hud, test_plan_page, test_cw0_byte_gate): 95 passed, 0 failed. compile_check: 640 scripts, 0 failed.

## For Alex (calls made for you tonight; change any)

1. **Ticket 01 changes the approved spec.** UX_WAR_TABLE §3.4 says order numbers "re-flow when a placed order is cancelled". They now
   stay for the turn. I did not edit `design/` (the rule): §3.4's two lines on re-flow need your amendment, or drop the commit.
2. **Ticket 01, two small calls.** (a) A cancelled LAST order leaves no gap: the next order takes its number (a slip put right reads as
   the same order). A number cancelled in the middle is never handed out again that turn. (b) A road move sent another way ("Change
   route") keeps its number; it used to go to the end and take a new one.
3. **(Overtaken: the successor session re-recorded the fixture in 3e9a281 and set the depth to 12. What follows is what I had found.)
   The byte-gate fixture is stale on main at full depth, and I left it.** `tests/fixtures/cw0_legacy_digests.json`: 2 of 72 games
   differ (turn 10 and turn 12), moved by your 12-11 relief rule (32ed9d9), unseen because the suite replayed 3 turns. It is a meant
   change, so the fix is a re-record (`tools/cw0_gate.gd`, the ticket 09 file has the line), after which the test's depth can go from
   8 to 12 for about 30 s more. I did not re-record: the AI lane is changing play tonight on another branch, and a gate should be
   re-recorded once, by whoever merges.
4. **Ticket 15 wants one word from you:** "keep as is" (the recommendation), or B (the army goes inside), C (an order choice), D (the
   empty fort only). `docs/tickets-1210/15-options.md`. And `design/M3C_SIEGES.md` still describes the pre-12-11 relief rule.
5. **Ticket 10:** while the tray's list of orders in words is on offer (words cut), a token's own tooltip is off; the list's lines
   carry it. Say if you want both.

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

## Ticket 09: the byte gate replays 8 turns (was 3)

Built by a helper agent in its own worktree, picked onto this branch (9807fad); its test re-run here: 7 passed, 0 failed.
**What changed.** `tests/test_cw0_byte_gate.gd` replays 8 of the fixture's 12 turns for all 72 games (was 3), past the turns (4-7) where
the magic games once went stale unseen; with `-- --slow-probes` (or `ASCENDANT_SLOW_PROBES=1`) it replays all 12. A new check keeps the
default at 8 or more. The repo has no CI test job (`.github/workflows/main-push.yml` only wakes the director), so no workflow was
invented; the nightly line is in the test's header and the ticket: `godot --headless --path . -s tools/cw0_gate.gd` (exits 1 on a
mismatch).
**Cost.** The test file takes 67 s at 8 turns (32 s at 3), 106 s at 12, measured with another suite running.
**Proof it sees staleness.** One digest changed at turn 6 of `magic_fog_crown_first`: the test went red naming that turn; restored, green.
**Found, not fixed (For Alex 3).** The full gate on main reports 2 of 72 games stale: `none_sieges_crown_first` from turn 10 and
`magic_sieges_clans_first` on turn 12. Both match on 69d9ef7 and differ on 32ed9d9, the 12-11 relief rule (ticket 15's ruling). That
commit's note "no two-seat record moved" was read off the 3-turn replay. The fixture is untouched. The default 8 turns would NOT have
caught this one (turns 10 and 12): only the full depth does.

## Ticket 15: the options, measured (nothing built)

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
