# Cloud run 2026-12-22/23: the play branch (every lane's interface in one build)

Branch `claude/ascendant-play-1222`. It starts at `claude/ascendant-harvest-1222` d1ecf0f (healing, the 1-turn fort wait, the approved
art) and merges six of tonight's lanes into it, with real merges. This file is the integration lane's log: the switches first, then what
was merged, what broke and was fixed, what was looked at, and what was not.

## Every switch, its default on this branch, and where to flip it

| what | default here | flip it in the game | flip it in the code |
|---|---|---|---|
| Resting and mending (healing) | **on**, with each faction's lever | start with `-- --healing=off` | `data/mending.gd`: a lever's `"on"`; `MendData.default_rules()` |
| A captured fort recruits after | **1 turn** | none | `data/forts.gd` `CAPTURE_WAIT` |
| Hired commanders (Clans prices retuned, f512594a) | **on** (the box is ticked) | New game, bottom Rules group: "Hired commanders" | `ui/new_game_screen.gd` `OFFICERS_DEFAULT` |
| Pace | **Standard** | New game, the seed's row: "Pace" (Quick, Standard, Long) | `data/pace.gd` `DEFAULT` |
| Faction looks | **on** | Settings: "Faction looks" | `ui/settings_store.gd` `faction_looks` |
| Announcement panels | **All** | Settings: "Announcements" (All, Major only, Off) | `ui/herald/herald_settings.gd` `default_mode` |
| Province defence (levies) | **off** (the picker starts on "Defence: off") | New game, bottom Rules group: the picker; or `-- --defense` | `rules/defense_rules.gd` `DEFAULT` |
| Levies that delay a capture ("contested") | **off** | the same picker: "contested" | the game's flag `defense_delay`; the bench: `ASCENDANT_DEFENSE_DELAY=1` |
| Stronger levies | **off** | the same picker: "strong levies" | the game's flag `defense_strong`; the bench: `ASCENDANT_DEFENSE_STRONG=1` |
| Neutrals (who holds the unowned land) | **Free Holds**, the game as it ships | New game: the picker beside Independents ("Neutrals: Free Holds / Varied / Shuffled / Landmarks") | `ui/new_game_screen.gd` `NEUTRALS_DEFAULT` |
| Map | **the Twin Isle** (two seats), **Noonfork** (three) | New game: "Map" (Highnoon, 28 provinces, is in the list) | |
| The Pack Feeds (a Clans army that wins mends a tenth at once) | **on** (the harvest lane's new Clans baseline) | with healing: `-- --healing=off` turns all resting off | `data/mending.gd`: the lever's `"on"` |
| Levies give no spoils (a diagnosis switch) | **off** | none | the bench: `ASCENDANT_DEFENSE_NOSPOILS=1` |
| Win by land (games of three) | **on** | New game: "Win by land" (shows with three seats) | `ui/new_game_screen.gd` `LAND_WIN_DEFAULT` |
| Candlewake (preview) | **off** | New game: "Candlewake (preview)" | never saved; a rematch ticks it again |
| Harvest design (the Candlewake's dead) | **as it is** (none) | New game, with the preview ticked: "Harvest" | `-- --harvest=<id>` |
| Army upkeep | **off** | New game, bottom Rules group: "Upkeep: off / on"; or `-- --upkeep=on` | `rules/upkeep_rules.gd` `DEFAULT` (`TRIAL` is what "on" means) |
| Caster commanders | **off** (the box is not ticked) | New game, bottom Rules group: "Casters" | `ui/new_game_screen.gd` `CASTERS_DEFAULT` |
| Research (the tech tree's length) | **Short**, today's tree | New game, the seed's row: "Research: Short / Deep / Two tracks" | the bench: `ASCENDANT_RESEARCH=deep|tracks` |
| The six systems (rulers, paths, forts, magic, fog, independents) | **on** | New game: the six boxes | `NewGameScreen.default_systems()` |

**Not merged, ready to try:** the commanders lane's later work on `claude/ascendant-commanders-1222` (final head d4b587a; f512594a is what
is merged here): the computer splitting an overstretched stack further, the Candlewake computer gathering its leaderless bands, a leader
sent to a host, the caster's face. By the director's decision it stays on its own branch: that lane's clean row showed commanders are not
what decides the Candlewake's duel. **The duel balance of record** is the pace lane's 120 duels a pairing on this branch (ab217c77, hired
commanders on): Crown v Clans, Crown 40%; Crown v Candlewake, Crown 55%; Clans v Candlewake, Clans 63% (see "Benches" below).

Quick start plays the same defaults as the New game screen (hired commanders added to it here; it had the pace and healing already).
Anything a lane left off is still off. No rule, number or computer-play default was changed here except the two rows in bold-off above
that the director asked for (levies off).

## What is merged, in this order (heads as fetched at the time of each merge)

| # | branch | head | conflicts |
|---|---|---|---|
| base | `claude/ascendant-harvest-1222` | d1ecf0f | |
| 1 | `claude/ascendant-playnotes-1222` | baa75b28 | none |
| 2 | `claude/ascendant-announce-1222` | dab66712 | none |
| 3 | `claude/ascendant-commanders-1222` | 0dad48c8 | 3 files: `rules/game_state.gd`, `tools/autoplay/simulator.gd`, `tools/faction_audit.gd` |
| 4 | `claude/ascendant-pace-1222` | d6ad72c7 | 10 files (it carries an early provdef; see below) |
| 5 | `claude/ascendant-provdef-1222` | b4c31e89 | 2 files: `tools/autoplay/simulator.gd`, `ui/chronicle/chronicle_model.gd` |
| 6 | `claude/ascendant-factionui-1222` | 1c62c305 | none |
| + | e2da733 (on `claude/ascendant-tickets-1217`) | e2da733 | none. `design/UX_WAR_TABLE.md` 3.4: order numbers stay for the turn. Merged on the owner's yes, relayed by the director; a merge of an existing commit, not an edit made here |

**The second pass (12-23, about 06:10 UTC), on top of the first, in this order:**

| # | branch | head | conflicts |
|---|---|---|---|
| 7 | `claude/ascendant-pace-1222` (first: it carries the shared balance check, `tools/balance/check.py`) | 473dfd1b | none |
| 8 | `claude/ascendant-harvest-1222` (The Pack Feeds, lower resting rates, a bolder computer) | 339e24e0 | none |
| 9 | `claude/ascendant-playnotes-1222` (army tags, storm toggle, health next turn, instant merges, Join and Leave the ruler; then the Merge hover fix and grouped recruits in the Plan) | da001a39, then e701f9d9 | 2 files, both "the same lines arrived twice": this branch's side kept |
| 10 | `claude/ascendant-commanders-1222` (command size, a ruler leads the unled army it stands with) | fbe623d8 | none |
| 11 | `claude/ascendant-announce-1222` | 1cad9a2f, then e4d3fb6b | `ui/path_view.gd`: its glance line and the pace's cost, both kept |
| 12 | `claude/ascendant-provdef-1222` (the Province defence picker) | d65b91ca | `ui/new_game_screen.gd`: its picker taken, my tick box dropped, the picker moved to the Rules row; `DEFAULT` still `false` |
| 13 | `claude/ascendant-factionui-1222` (painted wax for the Candlewake) | 3cfa9399 | `ui/skin/faction_skin.gd`: its new box code with the no-crest mark kept |
| 14 | `claude/ascendant-neutrals-1222` (varied neutrals, Highnoon), **on the director's word of 06:04** | 413b02be | 10 files, all keep-both; `GameState._finish` now takes harvest, healing, upkeep, commanders, pace and neutrals |

**The third and fourth passes (12-23, 07:20 to 08:35 UTC).** Each lane's newest head at the time, in this order: commanders f95aff6b,
playnotes cb0e94c6, neutrals 74b3eacb (Longmarch and Broadmead), factionui 164b809d, techtree f4056d5b, playnotes 7d431a3c, announce
b890f899, commanders **f512594a** (the Clans' commander prices retuned), factionui 76b5453b, playnotes 7b551b0f, harvest **df71f305**
(the Upkeep picker and the "taken" harvest design, both off), techtree 1e880257 then **c2fdfead** (Research: Two tracks), playnotes
**36976194** (a seat's fog view no longer fails to load). Conflicts, all keep-both: `GameState` (casters; the systems list),
`simulator.gd`'s flags, `ui/new_game_screen.gd` (each lane's control), `rules/province.gd` (guard beside defense),
`rules/wick_rules.gd` (the Vigil-Keeper and deep research's shelter), `rules/turn_resolver.gd` `_fight` (the no-spoils switch outside,
the harvest lane's "beside" inside, as that lane wrote it), `tools/faction_audit.gd` (`rules/rules_codex.gd` is 86).

Not merged: `claude/ascendant-landwin-1222`.

**How the conflicts were settled.** Every one was two lanes adding a line at the same place (a new field of the game's state, a new flag
of a new game, a new event type, a new row of the faction audit), so every one was settled by keeping both. No lane's line was dropped.
`GameState._finish` now takes healing, upkeep, hired commanders and the pace together; the faction audit's count for
`rules/rules_codex.gd` is 68 (56 + healing's 3 + the commanders' 9), and its test passes.

## Choices made alone, and how to undo each

1. **Province levies are off** (`rules/defense_rules.gd`, `DEFAULT := false`): the director's instruction. Undo: set it to `true`; the
   one test line that says "off on the play branch" (`tests/test_province_defense.gd`) flips with it.
2. **The New game screen's bottom row holds "Rules": Pace, Hired commanders, Province levies.** The pace lane and the commanders lane
   had each put their control at an end of the seed's row. Together the row was crowded and pushed the panel 36 px off a 1280 window
   (`test_screens_fit` failed). A row of their own in the body made the default screen scroll at 1600x900 (the same test). The pinned row
   beside Back and Start had the room and costs no height. Undo: revert the commit "New game screen: pace, hired commanders...".
3. **Province defence is a picker on the Rules row** ("off", "levies", "strong levies", "contested"), starting on off. It is the
   provdef lane's own picker, moved here from the seed's row at the director's word; the tick box this lane first made is gone.
4. **Quick start hires commanders** (`quick_start_config` adds `officers` when `OFFICERS_DEFAULT`): the commanders lane ticked the box on
   the New game screen but Quick start did not ask for them, so the two ways to start a game played different rules. Undo: delete the
   two lines; `tests/test_three_factions.gd` has one line to match.
5. **A bug fix outside the lanes: the middle seat of a game of three.** See "What was fixed", 4. Undo: revert the commit "A person in
   the middle seat...".
6. **Three small marks for the faction looks** (`skin_over`, `skin_picture`, `skin_no_crest` in `ui/skin/faction_skin.gd`), each used by
   one screen. They are additions to the looks lane's code, written the way its own `skin_off` is. Undo: revert the commit "Faction
   looks on the merged screens...".

## What was fixed after the merges

1. **The New game screen fell off a 1280x720 window** (two lanes, one row). Fixed as choice 2. *(test_screens_fit: 2 tests red, now green)*
2. **Quick start's frozen-dice test** did not know the `officers` key (choice 4). The test was updated; the game is right.
3. **Faction looks on screens the looks lane had not seen:**
   - *Armies panel (playnotes):* a row's words lie over its button without being inside it, so the look inked them for the panel behind:
     dark ink on the Crown's blue button, pale gold on the Clans' bone button. The row whose army was not selected could not be read.
     Now they are inked for the button under them.
   - *Recruit rows (all lanes):* under the Clans' look the unit portraits were inked nearly black, because a look re-inks a button's icon
     on a light face and a portrait is an icon. Portraits are now left alone.
   - *The battle's "Why did that happen" panel:* the look's crest hung over the end of the title. That panel hangs no crest now.
4. **A person in the middle seat of a game of three lost the game's rhythm (an old bug, found by playing the Clans from seat 2).** When
   the last seat's computer resolved the turn, the first seat's computer was due and nobody played it: the top bar said "Watching", the
   Chronicle was empty, and the person's next End turn ended that computer's turn for it, with no orders. It dates from October; it
   needs a computer before and after the person, so it only shows with three seats. Fixed in `GameScreen._advance`;
   `tests/test_middle_seat.gd` plays three turns from each seat and fails without the fix.

## What the later passes broke, and the fixes

- **The Rules row twice outgrew a 1280 window** (the Casters box, then the Upkeep picker). Now: the seed's row holds Seed, New seed,
  "Research: Short", "Pace: Standard" and Map (the two pickers that set how long research takes sit together); the bottom Rules group
  holds Hired commanders, Casters, "Defence: off" and "Upkeep: off", in a box with a tighter gap. The defence picker's entries read
  "Defence: ..." instead of "Province defence: ..." to save 80 px. Pictures `setup_*.jpg`.
- **`test_portable_round` went red with the tech tree** (`rules/deep_research.gd` called `round()` twice). Both calls go through
  `PortableMath.round_i`; that lane made the same change on its branch (c2fdfead).
- **The looks lane's self-drawn-ink test** flagged the Armies panel's order pip; it stands on its own disc and is in that test's list.
- **The gold line with the Chronicle open** is fixed (see For Alex, 4b).

## Benches on the play branch (tools/balance/check.py's recorder; Standard; resting with The Pack Feeds on; no levies, no upkeep)

| row | result | read |
|---|---|---|
| Twin Isle duels, 60 a pair, hired commanders on, **before** the Clans' price retune (ab5dbedd) | Crown v Clans: Crown 36%. Crown v Candlewake: Crown 58%. Clans v Candlewake: Clans 63% | the Clans won about 64% of either duel |
| the same **after** the retune (89d41cb6's rules) | Crown v Clans: Crown **45%** (27 of 60). Crown v Candlewake: Crown **65%** (39 of 60). Clans v Candlewake: Clans **63%** (38 of 60). 0 problems | Crown-Clans is in the 40-60 band; **the Candlewake now lose both their duels at about 64%**. The commanders lane's own bench read 52 and 60 on those two; the seeds and seat rotation differ |
| Highnoon, Varied neutrals, hired commanders on, land win on, 60 games (ab5dbedd) | Crown 40 / Clans 42 / Candlewake 18; median 31 turns, decided turn 21, rival battles 11 a game, quiet last-third turns 39%, 0 problems | against the pace lane's row without commanders (53 / 15 / 32, decided 17): commanders move about 27 points to the Clans there |

**Duels at 120 a pairing, played by the pace lane on this branch at ab217c77** (the current code; commanders on): Crown v Clans: Crown
40%; Crown v Candlewake: Crown 55% (67% sitting first, 42% second); Clans v Candlewake: Clans 63%. 0 problems. With twice the games
the Crown-Candlewake duel reads in band (the 60-game row above read 65%), and the faction on top in duels is the Clans (60% and 63%).
Rows on that lane's branch, `docs/bench-1222/pace/play-branch-duels/`.

**The 120-game row of the first brief, played by the pace lane on this branch at 89d41cb6** (hired commanders on, Free Holds, Standard):
Noonfork Crown 36.7 / Clans 28.3 / Candlewake 32.5, median 25 turns, decided 16; Highnoon 40.8 / 30.0 / 29.2, median 31, decided 20.5;
pooled 240 games 38.8 / 29.2 / 30.8, 0 problems. Its rows are on that lane's branch (`docs/bench-1222/pace/play-branch-120/`).

Not run here: that row (above, by the pace lane); the
Highnoon row with upkeep and strong levies (the harvest lane played upkeep itself: 43 / 33 / 23 pooled; provdef plays its own);
any row on the final head's rules. **"FogRules.view_state ... no siege is recorded":** it did not appear in any of the 300
recorded games above (0 problems in every row) nor in the six whole games played on the screen; the playnotes lane found and fixed
its cause (36976194), which is merged.

## A. Compile check and the suite (Godot 4.5.1)

- `tools/compile_check.gd`: 727 scripts, 0 failed.
- First full run on the merged tree, before any fix: **2811 passed, 3 failed** in 258 files (the three are items 1 and 2 above).
- The two reds known from the playnotes lane are green: `test_mvp3_polish` (the system row's order, with "armies") 16 of 16, and no
  test of the gold hover's codex line failed.
- The first push, d17d1887: **2815 passed, 0 failed** in 259 files.
- The second pass (f92485b9's code, pushed as d2d99675): **2875 passed, 1 failed** in 267 files. The one red was the playnotes lane's own
  (`test_tooltip_diet`, the Merge button's hover was 9 lines against 8), fixed by its head e701f9d9, merged next as 8b13af1c. On 8b13af1c
  the 23 test files around that merge were run (212 passed, 0 failed), not the whole suite again.
- The third pass, 4e3e9134: **2920 passed, 1 failed** in 270 files (the tech tree's `round()`, fixed in 89dbd9ec).
- **The final code, 8141ade9: 2940 passed, 0 failed in 271 files**, compile check 759 scripts, 0 failed. What came after it changed
  no code: this log and the playnotes lane's log (cef9af90).

## B. Pictures (`docs/cloud-run-1222-play-shots/`)

One game of three on Noonfork with this branch's defaults, played from each faction's seat by `tools/shots/integration_shots.gd`.
**Staged for the pictures:** the seat starts with 160 gold and a full research pool, and marches on a neighbour on turn 1 so there is a
battle. This box draws with a software renderer: colours are brighter than a real card and trees are white dots.

| picture (one per faction: `kingdom_`, `beasts_`, `candlewake_`) | shows | what is still wrong |
|---|---|---|
| `1_map_province_card` | the map and the capital's card in the look | the look's crest hangs over the bottom of the Magic chip in the system row |
| `2_army_card` | the army card: "Led by Ser Rohese Dunmore, Knight Captain", Split, Merge all, Swap commanders, Give commander | an empty band above the army's name (the room the status line takes when there is one); the Candlewake's card is long, "Armies here" is under the fold |
| `3_armies_panel` | the Armies panel (R) with a march given from it, the order in the row, the token in the tray | fixed here: the unselected row. Still: the small strength icon on the Clans' bone row is pale |
| `4_recruit_hire_row`, `4b_recruit_hired` | "Hire a commander to lead an army (one a turn)" and the three kinds with prices; after a hire the three grey out | the fourth recruit row is cut by the card's foot (it scrolls) |
| `5_research_queue` | the research screen with the announce lane's pictures on the cards, the queue ("In queue: 1st / 2nd", Then with Up, Dn, X) and the Roads | the Oath cards' "Queue... (preview first)" is the longest button on the screen |
| `6_plan` | the Plan: three orders as sentences, the gold sum, the seal | fixed since the first push: the gold line no longer runs under the rivals' plaque |
| `7_announcement` | an announcement panel ("Drillyard researched", the game's own, not staged) in the look | it comes up over an open card, which is what a modal does |
| `8_chronicle` | the turn's news in the Chronicle | nothing new |
| `9_battle` | a battle in the look, the Why panel open | the Candlewake's fighters are still the code-drawn white figures (their art waits in the Review Table) |
| `three_looks_3_armies_panel`, `three_looks_4_recruit_hire_row`, `three_looks_7_announcement`, `three_looks_9_battle` (one file each, no faction prefix) | the same screen in the Crown's, the Clans' and the Candlewake's look, side by side | small: for telling the looks apart, not for reading text |
| `drag_merge_1_dragging`, `_2_dropped`, `_3_marching`, and `drag_merge_strip` (the playnotes lane's scene n10d) | one army's plate dragged onto another: the merge shows at once, "Leads 6/6 units", and the merged army marches the same turn | the Twin Isle, two seats; the Crown's look only |
| `setup_1_newgame_as_it_opens`, `setup_2_newgame_three_seats`, `setup_3_newgame_pace_list` | the New game screen: as it opens, with three seats and the preview, and the pace list open | with three seats the body scrolls (the map preview is under the fold), as before tonight |

## C. Played

- **Through real input (the repo's monkey, `tools/qa/run_monkey.sh`), one game per faction**, 12 minutes each, seed 7, Quick start's
  defaults: the Crown 91 gestures, the Clans 73, the Candlewake 84. **No crash, no hang, no script error.** The only error line is this
  box's renderer ("Screen space AA is currently unavailable"). It is shallow: at about 2 frames a second each reached turn 3.
- **A whole game per faction on the real game screen, headless** (`tools/qa/full_game.gd`, new: a scripted hand in one seat gives every
  order through the screen's own paths, the computer plays the other two; a game of three on Noonfork, seed 7, this branch's defaults):

  | the hand plays | ended | winner | announcement panels | End turn refused | script errors |
  |---|---|---|---|---|---|
  | the Crown (seat 1) | turn 26 | the Clans | 13 | 0 | 0 |
  | the Clans (seat 2) | turn 14, out of the game | the Candlewake | 4 | 0 | 0 |
  | the Candlewake (seat 3) | turn 30 | the Crown | 16 | 0 | 0 |

  The hand is no player (it recruits, hires, marches on the nearest land that is not its own); the point is that nothing errors.
  **Again on the final head (8141ade9, with the fog fix), fog on:** the Crown to turn 22, the Clans to turn 29 (out), the Candlewake
  to turn 20; 0 refused End turns, 0 script errors, 11 / 4 / 13 announcement panels.
- **"FogRules.view_state ... no siege is recorded":** see the bench note below.

## What was not checked

- Nothing was looked at on a real graphics card, on Windows, or at Large text (125%).
- The pictures are of turn 1 and 2. No picture of a late game, of a siege, of the muster board, of the Settings panel or of the codex in
  the three looks beyond what the looks lane itself pictured.
- Hotseat (two people) was not played on the merged branch; the suite's hotseat tests pass.
- Province levies ticked on was not played by hand here (its own tests pass; it is off).
- Sound was not listened to.

## The second night (12-24 UTC): merges onto 558776e9

Rule for every row: the lane's own whole suite green first, then merged in a side worktree, then this lane's whole suite there, and
only then pushed. Defaults stay as they are except fault fixes and the First game entry.

| # | branch | head | conflicts | whole suite on the merge | what changes for a player |
|---|---|---|---|---|---|
| 1 | `claude/ascendant-firstgame-1223` | 32c8fe56 | none | b1016a7e: **2980 passed, 0 failed**, 276 files; compile 777 / 0 | a "First game" button on the title screen (between Continue and New game) and on the New game screen: a guided opening on its own small map, two short faction lessons, a farewell card; four first-time hints, and a "First-time hints" switch in Settings. The hire buttons read "20 gold · leads 4"; the storm toggle reads "Storm this turn instead?" |
| 2 | `claude/ascendant-ending-1223` | f0ff10f0 | none | fb9c8d4f: **3003 passed, 0 failed**, 277 files; compile 785 / 0 | a picker on the New game screen's Rules group, "Ending: land / Ending: Ascension", starting on land (off; `data/rites.gd` `DEFAULT`; `-- --ending=ascension`; the bench: `ASCENDANT_ENDING=ascension`). With it off, two things still change: the turn that ends the game always plays on the board, even with playbacks set to skip; and the results screen says "You lost: ..." when the only person loses, with a "Watch the last battle" button. Back is 40 px narrower and the Defence picker is cut to its shortest entry so the row fits 1280: **no other control fits on that row** |
| 3 | `claude/ascendant-firstgame-1223`, its second hand-over | 793c868e | none | cf387995: **3004 passed, 0 failed**, 277 files; compile 785 / 0 | only the guided First game: its script, hints and pointer (all three lessons play to a win; the farewell card comes up after the last turn's playback) |
| 4 | `claude/ascendant-ending-1223`, its second hand-over | 631fa848 | none | 4f25ded8: **3016 passed, 0 failed**, 277 files; compile 786 / 0 | the Ascension ending, still off (the picker starts on land): its rite, its mark on the map and the 2D board, its announcement panels, its lines in the standings and the Chronicle; outside its own files it touches the game screen's end-of-game hold and "out, watching" notice, a 2D badge while picking a march, and a few rule and data lines (`AscensionRules.steps_left`, `victory_check.gd`, `data/fog.gd`). That lane's numbers for it are in `docs/cloud-run-1223-ending.md`, "For Alex" |
| 5 | `claude/ascendant-ending-1223`, one sentence (9b44b857), then `claude/ascendant-players-1223` | 3776adfa | none | 81ce9de9: **3084 passed, 0 failed**, 281 files; compile 791 / 0 | fault and clarity fixes from fresh players' whole games, no rule or balance number changed. One behaviour fix: in a Two-tracks game an Oath and a research can be ordered in the same turn. Forecasts say what they don't know ("likely win 24/24, mandates unseen") and lead with neighbours who could join; the battle report names the loser and a hidden mandate; the goal is on the guide line ("Win: take Fangridge. Lose: Crownkeep falls."); the land ending is called "Ending: conquest"; "Lock in build" stays on screen at 125%; the storm banner keeps off cards and panels; the Recruit list shows at once and holds still; the Plan warns when orders empty the capital with an enemy next door; End turn is pinned in its corner; one question before a turn with no orders; at most two announcements at a turn's start. **Known gap, by that lane:** the "X can reach your capital in 2 turns" warning disappears when an army of yours stands in the neighbouring province the check uses; its fix comes in that lane's second hand-over |
| 6 | `claude/ascendant-players-1223`, its second hand-over | f6442f52 | none | 2a76db3f: **3096 passed, 0 failed**, 282 files; compile 792 / 0 | **closes the gap of row 5:** "The Crown can reach your capital in 2 turns" appears when it should, and dangers stand above the orders in the Plan. One behaviour change in `rules/`: a ruler leads the first army by number (the 10th used to come before the 3rd). Plan lines name the army and give a siege's length; the march card says "walls 6, down in 6 turns"; a playback cuts to a fort breached off screen; a neutral keep's walls read "no use to the Free Holds; +4 once owned"; the Menu no longer says "The game is over" while the last turn still plays |
| 7 | `claude/ascendant-ai-1223` (the computer player), on the director's word | 73f27bbf (code bd96bc1), then its log at 35ff2ead | none | d8f18ffe: **3104 passed, 0 failed**, 282 files; compile 794 / 0; `test_middle_seat` then `test_muster_board3d` in one process: 5 passed, 0 failed | the computer plays differently in games with hired commanders (the default): **the sortie**, its capital's garrison steps one province out when no enemy can reach the capital that turn and it beats what it would meet at 90% (Normal and up); and **the Candlewake's band gathering and leader-to-host** (the commanders lane's d4b587a, held off this branch the night before). The two dead bench switches (`ASCENDANT_TITHES`, `ASCENDANT_WAKE`) are gone. No rule or price changed |

**Balance, the computer-player merge (that lane's rows, not this lane's):** sortie off -> on, the same seeds, band gathering ON in both halves.
Games of three, 480: Crown / Clans / Candlewake 41 / 27 / 27 -> 42 / 28 / 25; rival battles a game 7.5 -> 9; quiet late turns 51% -> 49%.
Duels, 60 a pairing: Crown v Clans, Crown 45% -> 43%; Crown v Candlewake, Crown 67% -> 64%; Clans v Candlewake, Clans 64% -> 65%.
**The Candlewake's band gathering and leader-to-host were on in both halves and have never been measured on their own**; that lane has a
full run without them queued, and its rows go to the ledger. To turn each off, both in `ai/ai_player.gd`: `AIPlayer.sorties = false`
(the bench: `ASCENDANT_SORTIE=off`) for the sortie; `AIPlayer.sweep_bands = false` (the bench: `ASCENDANT_SWEEP=0`) for band gathering
and leader-to-host together.

| # | branch | head | conflicts | whole suite on the merge | what changes for a player |
|---|---|---|---|---|---|
| 8 | `claude/ascendant-players-1223`, its third and last hand-over | e7820c4a | none | 61e16242: **3107 passed, 0 failed**, 283 files; compile 795 / 0 | a relief of a besieged fort has one forecast (`rules/forecast.gd`: the garrison's siege forecast counts a relief already ordered): the Plan's sallies read "with the relief", and the fort panel counts every army ordered in; a sacrifice queued this turn is counted in the siege odds; the siege alert says "You, if they storm this turn: ..."; with a finished research path the reminder says so and points to Magic; the recruit hover says "Room for 3 more now" |
| 9 | `claude/ascendant-ai-1223`, log and ledger only | 04c02b7d | none | **not run, on purpose:** against the merged 35ff2ead it differs only in `docs/cloud-run-1223-ai.md`, `balance-ledger/ledger.jsonl` (7 rows) and their saved games under `balance-cache/`; no script, rule or data file. Checked instead: that diff, and `tools/balance/test_ledger.py` (OK). The last whole suite stands: 3107 passed, 0 failed on the code of row 8 | nothing. `AIPlayer.sweep_bands` (the Candlewake's band gathering) is left on: whether it stays is the owner's decision |

## HANDOFF (kept current)

- **Head and suite:** 709022e8: **2961 passed, 0 failed in 274 files**, compile check 765 / 0. It adds the pace lane's c4b00987, the
  balance ledger (`balance-ledger/ledger.jsonl`, appended by `tools/balance/check.py` on every run; commit it with `balance-cache/`;
  keep the `merge=union` line in `.gitattributes`). That head also carries two bench switches that are off as shipped and touch rule
  files (`ASCENDANT_TITHES=flat5`, `ASCENDANT_WAKE=free6`); in `AscensionRules.income_parts` the tithe goes through
  `RulerRules.flat_pay` on the deep tree's count, which is the old sum with both off. The recorder's code key changed, so the first
  check after this replays its games.
- Before that, 073999eb: 2957 passed, 0 failed in 272 files, compile check 763 / 0. It adds the neutrals lane's a95a56cd
  (medium and large generated lands in the Map picker; on a generated land each seat's Noonmark stands in its own part) to e589f6b3.
- Before that, e589f6b3: 2952 passed, 0 failed in 272 files, compile check 763 / 0. It is 7db95a85 (code 8141ade9, 2940 / 0)
  plus the neutrals lane's Landmarks head bb11056b ("Neutrals: Landmarks", a fourth setting of the picker beside Independents; off). Pictures were retaken on c11f5722
  (every lane's final head but the fog fix).
- **Not merged, ready to try:** the commanders lane's work after f512594a (its branch, final head d4b587a); see the note under the switch table.
- The ledger came after the director's "nothing else tonight" (13:01 UTC), at the owner's request.
- **Rolling integration:** when a lane pushes, `git fetch origin <branch>`, `git merge --no-ff FETCH_HEAD`, record the head in the table
  above, `tools/test_parallel.sh` (about 35 minutes with 4 jobs), retake the affected pictures
  (`tools/shots/integration_shots.gd`, then JPEGs into `docs/cloud-run-1222-play-shots/`), push.
- **Traps:**
  - `rules/defense_rules.gd` `DEFAULT` must stay `false` after every provdef merge (that lane keeps it `true`).
  - `GameState._finish` takes positional arguments from six lanes: harvest, healing, upkeep, commanders, pace, neutrals. Every lane
    that adds one conflicts there; add at the end and at both call sites.
  - After a merge that touches `rules/`, `ai/`, `data/` or `tools/autoplay/`, the shared balance check's cache key changes: the first
    `tools/balance/check.py` run repopulates `balance-cache/`; commit it.
  - The pace branch carries old merges of provdef and commanders; merge those lanes' own heads after it.
  - New controls for the New game screen go on the bottom "Rules" row or in the six boxes; the seed's row is full, and the default
    screen has about 10 px of height to spare at 1600x900.
  - A screen that lays words over a button (not inside it) must set `skin_over`, or a faction look inks them for the wrong face.
  - A test that makes a game on Noonfork and ends at once must let the land bake finish (see the end of `tests/test_middle_seat.gd`),
    or the test process never exits.
  - Never run the suite and the bench together.
- **Tools added:** `tools/shots/integration_shots.gd` (the pictures), `tools/qa/full_game.gd` (a whole game on the screen, headless).

## For Alex

1. **Play this branch: `claude/ascendant-play-1222`.** It has tonight's interface work in one build: your playtest fixes (the Armies
   panel, gold left, Round N, Watch playing by itself, the shorter texts, rival marches, the lag fix), the research queue and the
   announcement panels, hired commanders, the pace picker, and the three faction looks.
2. **On Windows**, in the project's folder:

   ```
   git fetch origin && git checkout claude/ascendant-play-1222 && git pull
   "C:\path\to\Godot_v4.7-stable_win64.exe" --path .
   ```

   (or open the folder in the Godot project list and press F5). 4.7 plays it, but it rewrites `.import` files as it opens the project:
   never commit those; `git checkout -- .` afterwards puts them back. With 4.5.1 nothing is rewritten.
3. **What a new game plays without you touching anything:** all six systems, healing, forts that recruit a turn after capture, hired
   commanders, Standard pace, the faction looks, announcements. **Province levies are off**: their balance isn't right yet. To try them,
   tick "Province levies" at the bottom of the New game screen.
4. **Your calls:**
   - (a) The New game screen now has a "Rules" group at the bottom, beside Back and Start: Pace, Hired commanders, Province levies.
     **My pick: keep it there**; the seed's row could not hold them (picture `setup_1_newgame_as_it_opens.jpg`). To undo: revert the
     commit named in choice 2 above.
   - (b) With the Chronicle open, the top-left plaque's gold line was cut by the rivals' plaque. **Fixed in the second pass:** while
     the Chronicle is open and orders are queued it reads "Gold 125 left of 160 (+14)", without "per turn"; the hover has the whole sum.
     To undo: revert the commit "The realm plaque's gold line drops 'per turn'...".
   - (c) If you play from seat 2 in a game of three, that now works (it did not before tonight; see "What was fixed", 4).
5. **What still looks wrong** is the right-hand column of the pictures table above. The two that matter most: (b), and the empty band at
   the top of the army card.
