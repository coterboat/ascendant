# Cloud run 2026-12-22: the research queue and the announcement panels (lane ANNOUNCE)

Branch `claude/ascendant-announce-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green).

## HANDOFF (kept current)

- **Follow-up done too (section C):** path pictures from existing art, cards cut to a glance, Oath queued only from its preview.
- **Done, both asks.** A: research can be queued (rules, saves, panel, top bar). B: announcement panels (one component, a table of
  events, a setting). Tests: `tests/test_research_queue.gd` (14), `tests/test_herald.gd` (19). Full suite 2,683 green (see "Suite").
- **No rule number changed.** Research was never lost in this game, so the queue changes no pace for people or the computer. The
  harvest lane was told; its benches stay valid.
- **To see it:** New game with Paths on. Research (top bar) > Research this on a card, then **Queue** on others; the top bar reads
  "then: X". End turns: when a project is done a panel comes up in the middle of the screen, after the marches have played.
  The Oath of the Forge: Crown, research Drillyard and Market Charters, then swear the Oath of the Forge (about turn 9 at the
  capital's 5 a turn). Settings > Announcements (right-hand column): All / Major only / Off.
- **Pictures:** `tools/shots/announce_shots.gd` makes them (header says how, and what is staged).
- **Next, if this session stops:** (1) merge with the other lanes (see "Merging"); (2) the commanders lane's names into the
  "commander slain" panel (one field, `Herald._commander_lost`); (3) For Alex 3 and 5 if he says yes.
- **Traps:** the panel has a CanvasLayer of its own (15), between Overlays (10) and HandoffLayer (20): moving a child of Overlays
  from inside its `child_order_changed` signal fails in Godot ("parent is busy"), so "stay on top" is done by layer, not by order.
  `tests/runner.gd` sets `HeraldSettings.default_mode = "off"` so older tests start their turns as before; a new test that wants
  panels sets the mode and puts it back.

## For Alex (calls made for you; each is a choice, my pick, how to undo)

1. **Research overflow was already safe.** Points were never lost: what a project leaves over stays in the pool, and so do points
   gained with nothing chosen. What was missing is what you asked for: lining projects up. *Pick:* the queue is a list behind the
   current project; when one is done the next starts the same turn, with the pool that is left. Still one project done a turn
   (the design's rule, §2.2), so a queue is exactly as fast as picking by hand every turn. *Undo:* nothing to undo in the rules; the
   Queue button can be hidden in `ResearchPanel._queue_button`.
2. **"Research this" with a queue behind it** puts that project first and keeps the rest waiting (what could no longer wait there,
   say a node whose prerequisite is now behind it, drops out). With nothing queued it replaces the target, as before. *Undo:*
   `ResearchHud.queue`, one line.
3. **An Oath is queued only from its lock-in preview** (changed after your note: an Oath is for the rest of the game). Queue on
   an Oath's card opens the preview; its button reads "Queue the Oath" and says what it closes. Only that queues it. When its
   turn comes it is sworn without asking again; until then it can be taken out of the queue. *Other choice:* stop the turn and
   ask at the moment it is sworn; that needs a pause inside turn resolution, which the game does not have.
4. **The empty queue.** No dialog. When a project is done and nothing is behind it, its panel says "Nothing is queued behind it." and
   has **Choose next** (opens Research). After that it is what the game did before: the top bar's "Research: pick one" with its
   "!" badge, or, if you end the turn anyway, research carries on along the same line by itself ("auto"). *Undo:* drop the line
   in `Herald._research_fields`.
5. **Which events get a panel** (`Herald.RULES`, one line each). **Major:** your Oath sworn, your people changed, a rival's people
   changed, a capital taken or lost, a fort lost, a ruler slain (yours or theirs), a rival out of the game, a rival's greater
   working you can see, the land win drawing near. **Minor** (left out by "Major only"): your research done, a fort taken, a
   commander slain, a rival's Oath. **Never:** an ordinary battle or province. *Change:* move a row's "major"/"minor", or delete it.
6. **No new art.** The panel wears the painted round medallions the Chronicle already has (each faction's own set), the new unit's
   portrait on a transformation, the ruler's portrait on a ruler slain. I spent **0 of the 120 Ludo credits**: new pictures would
   need your verdict in the Review Table first, and the existing ones fit. *If you want event illustrations:* say so; the panel
   takes a picture per row with no code change (`image` in the row).
7. **Said once, not twice.** While a panel tells a thing, the old turn-start notice for the same thing stays down (ruler lost, your
   transformation, a rival out, the land win). With Announcements Off those notices come back exactly as they were. *Undo:* the four
   `_heralded(...)` guards in `ui/game_screen.gd`.
8. **"Show me" ends the run of panels.** If three panels are waiting and you press Show me on the first, the other two are not
   shown; they are in the Chronicle (the button's tooltip says so). *Other choice:* bring the rest back after you have looked.
9. **Victory and defeat** got no panel: they already have the victory screen with its sting.
10. **Top bar:** "Research: Market Charters / 6/10 · turn 7 · then: Arbalests". I kept "turn 7" (the turn it is done) rather than
   "2 turns left", because every other research text in the game counts that way; say the word and it reads "2 turns".
11. **Sounds:** the existing stings only (research, capital, ruler), and not a second time when the turn report's own cue has just
   played the same one. No sound in a hot-seat fog game (the other player is in the room), as the report does.

## What was found (asked first)

- `AscensionRules.research_step`: gain, then if the target is paid for, pay and complete. "Points left over stay in the pool, and
  so do points gained with no target." At most one node a turn. After an ordinary node the target is empty; after an Oath its
  transformation is the target at once.
- Nothing chosen: no dialog. `GameSession.end_turn` carries research on along the line last researched (never an Oath or a
  transformation), recorded as an ordinary order, and the chip says "auto". If nothing can carry on, the chip reads
  "Research: pick one" with a "!" badge and the Chronicle has a "needs you" line.
- The computer plans its own research each turn (`ai/ai_paths.gd`); it never left points idle and gains nothing from a queue.

## A. The research queue

| what | where |
|---|---|
| `Faction.research_queue` (ids after the target; saved only when not empty, so older saves read and write as before) | `rules/faction.gd` |
| a research order may carry the queue: `{"type": "research", "node": id, "then": [ids]}`; without "then" it leaves the queue | `rules/research_order.gd`, `rules/order_book.gd` |
| `check_queue` (a node may wait behind its own prerequisite, a transformation behind its Oath, nothing behind an Oath that closes it), `advance_queue` (the research phase starts the next), `plan`, `plan_with_head`, `check_enqueue` | `rules/ascension_rules.gd` |
| `Forecast.research_plan`: when each queued node is done, the phase's own arithmetic | `rules/forecast.gd` |
| `queue_research_plan`, `research_plan`, `enqueue_research` | `rules/game_session.gd` |
| the card's **Queue** / "In queue: 2nd", the sidebar's **Then** rows with Up, Dn, X, the chip's "then: X" | `ui/research_panel.gd`, `ui/path_view.gd`, `ui/research_hud.gd` |
| private under fog like the target | `rules/fog_rules.gd` |
| the codex's Research orders and Research phase pages say it | `rules/rules_codex.gd` |

## B. The announcement panels

| piece | what it is |
|---|---|
| `ui/herald/herald.gd` (`Herald`) | pure: `RULES` (event type, variant, tier, rank, tone, medallion, sound, title, two lines, action) and `build(report, state, viewer)`. Reads only the viewer's own report and view. |
| `ui/herald/herald_panel.gd` (`HeraldPanel`) | the one component: picture, title, at most two lines, "n of m", Skip the rest, Read more, Show me / Choose next, Continue. Enter, Space, Esc. Built from the interface's own boxes, so it wears a faction look when that lane merges. |
| `ui/herald/herald_hud.gd` (`HeraldHud`) | when and for whom: after the playback, after the cover, once per seat; waits for an auto-watched battle; a loaded game does not repeat its last turn. |
| `ui/herald/herald_settings.gd` | Announcements: All / Major only / Off, in the settings file's `[herald]` section. |
| hooks in `ui/game_screen.gd` | 8 small ones: build it, `refresh()`, `begin()` / `announce()` around `announce_turn_start`, `take_land`, three `_heralded` guards. |

**Words.** A test holds every panel of every path node of all three factions to a title of at most 48 characters and one or two
lines of at most 100. The longest today is the Clans' Oath of Blood (99).

**Fog and hot-seat.** Panels are built from `turn_report_for(viewer)` and `state_for(viewer)`; a rival's research never makes one,
with fog off too. The panel is under the handoff cover's layer and only comes up once Ready is pressed; `refresh()` takes it down
if the seat changes. Tests: `test_under_fog_a_seat_is_told_only_what_its_own_report_holds`,
`test_the_panel_comes_after_the_cover_for_the_seat_it_is_for_and_once`, `test_a_panel_up_at_the_handoff_goes_with_its_seat`.

**Commander slain** reads the turn's start: an army destroyed in a battle that had a commander. It names the type ("Knight
Captain") today. When the commanders lane lands names, `Herald._commander_lost` is the one place to read them.

## C. Pictures for the paths, and the research screen's text cut (follow-up, same night)

You, looking at the queue picture: "It'd be cool to have art for the Ascension paths too. Maybe we could use what we have for
concept art." Done from art that exists; **nothing generated, 0 of the 80 credits spent**.

- **Every node has a picture** (`ui/path_art.gd`, `PathArt`). Oaths and transformations of the Crown and the Clans wear cuts of
  your own concept sheets (`assets/ui/paths/`, its README names the source of each cut; the originals in `assets/_concept/lore/`
  are not loaded by the game, so the cuts are copies). Tier I and II nodes wear the unit they improve or the land they make
  pay. The path's own banner sits beside the title. The Oath and transformation announcement panels now show the same picture
  as the card.
- **The cards are cut** to picture, name, cost (once, beside the flask), one effect line of two rows at most, and one short state
  line ("Done turn 4", "Needs Drillyard", "Closed"). The kind, the full effect with today's numbers and why a node is closed are
  on hover and behind "What it brings". The two paragraphs at the foot: the help text is the hover of a "?" button (a click opens
  the codex), the order line is one row with the whole of it on hover.
- **The sidebar and the Magic tab are cut too** (second pass): the sidebar is "5 a turn · 0 saved", the project with its bar and
  "Done turn 2, in 2 turns", the queue, and one line a road ("Living Iron: 70 to go · 14 turns"); the forecast's sentence and every
  sum are on hover. An arcana card says its cost once beside its name and caps its effect at two rows.
- **Oath pictures recut** wider (head and shoulders, the strip 92 px tall); the Oath of Blood is now a closer cut of the red figure
  of the transformations sheet, so all four Clans pictures share a ground.
- **A prize taken** (the neutrals lane's `prize_taken`) has its panel: "The Sun-Nail falls to the Thornmane Clans / It pays them 4
  gold and 2 research a turn." It reads the event's own numbers, so it does nothing until that lane is merged. Any new event is
  now one row of `Herald.RULES`: `{n_<key>}` is the event's own number or word, `{taker}`/`{loser}` the factions, and a
  `picture` (a `res://` image) in its numbers is shown in place of the medallion: a landmark found or taken needs no code.

| node | picture |
|---|---|
| **Crown**, the Sunstone Path (banner) | cut: `celestial_transformation_ex2.jpg` beside `black_armuy.jpg` |
| Drillyard / Arbalests / Remount Stables | portraits: Spearmen / Crossbowmen / Knights |
| Market Charters | codex plate: plains |
| Oath of the Dawn / Celestial Host | cuts: `knight_transformed.jpg` / `seraph_3.jpg` |
| Oath of the Forge / Living Iron | cuts: `knight_transformed_iron.jpg` / `iron_colossus.jpg` |
| **Clans**, the Old Ways (banner) | cut: `thornmane_transformations.jpg` |
| Boar Hide / Bone Fangs | portraits: Tuskers / Fangthrowers |
| Forest Stride | codex plate: forest |
| **Raiding Parties** | **GAP**: no approved picture of a raid. Shows the Clans' crest |
| Oath of the Grove / Thorn Wild | cuts: `thornmane_leader.jpg` / `thornmane_transformations.jpg` (left) |
| Oath of Blood / Blood Pact | cuts: `thornmane_bloodgod.jpg` (right) / `thornmane_transformations.jpg` (right) |
| **Candlewake**, the Pouring (banner) | codex plate `path_candlewake` (arrives with `claude/ascendant-artin-1222`) |
| Thicker Tallow / Hungry Gleaners | portraits: Wickwardens / Gleaners (artin) |
| Sitting Up Early / Brighter Flare | codex plate `the_wake` / portrait Hundred-Wick (artin) |
| Oath of the Kept / Golden Wake | portraits: Combwardens / Amber Saints (artin) |
| Oath of the Snuffed / Red Wake | portraits: Red Gleaners / Pyre-Walkers (artin) |

**The Candlewake depend on the art lane.** Their pictures are the ones accepted on 12-22, which are on `claude/ascendant-artin-1222`
and not on this branch. Until that merges every Candlewake card shows a plain card with no picture (`9_research_candlewake_gaps_today.jpg`);
after it, they fill in with no code change (the after picture below was taken on a scratch merge of the two branches).
The Candlewake have no concept sheet of their two transformed peoples, so their Oaths and transformations wear unit portraits,
smaller art than the Crown's and Clans' cuts: the one place where a new picture would help, and it would go through the Review Table.

## Pictures (`docs/cloud-run-1222-announce-shots/`)

One game against the easy computer, 1600x900, played through the screen's End turn. **Staged:** the Crown starts with a full
research pool so the Oath falls on turn 3; pictures 6 and 7 are four made-up events in one turn, to show "n of m".

| picture | shows | what is still wrong |
|---|---|---|
| `1_queue_panel.jpg` | Drillyard being researched, three queued under **Then** with their turns, "In queue: 1st" on the cards | Up / Dn / X are words, not icons (the icon set has no arrows); Market Charters shows both "Research this" and "In queue"; the status line is long |
| `2_top_bar_then.jpg` | the top bar: "Research: Drillyard · this turn · then: Market Charters" | the chip is wide with a long name (it is held to the top bar at 1280 wide by a test) |
| `3_research_done.jpg` | "Drillyard researched / Spearmen +3 maximum hit points. / Next: Market Charters." | a research panel every project may be too often for you: "Major only" leaves them out |
| `4_oath_of_the_forge.jpg` | your example: the Oath sworn, what it gives, what comes next | the first line wraps to two rows; the map behind is only lightly dimmed |
| `5_living_iron.jpg` | "You are Living Iron / Knights become Iron Knights. The Iron Colossus joins your roster." with the Colossus' portrait | the portrait and the round medallions are two shapes of picture |
| `6_several_capital.jpg` | 1 of 4, Skip the rest (3), Show me | staged events |
| `7_several_ruler.jpg` | 2 of 4, the ruler's portrait | staged events; nothing animates: the panel appears, it does not unfurl |

| `8_research_kingdom_before_after.jpg` | the Crown's research screen, before and after | the Candlewake picture below predates the second pass (sidebar cut, Oath recut) |
| `8_research_beasts_before_after.jpg` | the Clans' | Raiding Parties wears the crest (the gap) |
| `8_research_candlewake_before_after.jpg` | the Candlewake's, on a scratch merge with the art lane | portraits, not scenes, so the two sides differ only by colour at a glance |
| `9_research_candlewake_gaps_today.jpg` | the Candlewake's on this branch alone | no pictures until the art lane merges |

## Merging with tonight's other lanes

- `playnotes`: touches `ui/game_screen.gd` near `announce_turn_start` and the notices. My hooks there are single lines; keep
  `herald_hud.begin()` first and `herald_hud.announce()` last in `announce_turn_start`. Its enemy marches play in the board's
  playback, and the panels already wait for `board.playback_finished`.
- `factionui`: no styling file touched here. `HeraldPanel` uses `UiPalette.panel_style` and plain Buttons, which its `FactionSkin`
  wraps. Both lanes add a row to `ui/settings_panel.gd` after "Review orders": keep both.
- `commanders`: see "Commander slain" above.
- `harvest`, `provdef`: nothing shared.

## Suite

- Head with the code (the commit before this log line): **2,683 passed, 0 failed, 245 of 245 files, 0 script errors** (`tools/test_parallel.sh`, Godot 4.5.1);
  `tools/compile_check.gd`: 685 scripts, 0 failed. Baseline was 2,650; the 33 new tests are this lane's.
- The run before it failed 2 (`test_screens_fit`): the new Settings row made the settings panel too tall at 1280x720. The row moved
  to the right-hand column (under the battle settings) and the run above is the one after that.
- After section C (path pictures, the card cut, the Oath preview): **2,689 passed, 0 failed, 246 of 246 files**. The run before it
  failed 2, both mine: Close moved between the path tab and the Magic tab (the banner made one header taller; the header now keeps
  one height), and a fit test measured the footer line that is gone.
- After the second pass (sidebar and arcana cards cut, Oath recut, prize panel): **2,690 passed, 0 failed, 246 of 246 files**.
