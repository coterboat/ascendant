# 30 December: played by Alex, changed the same evening

Branch `claude/determined-einstein-6f5sop`. What Alex said while playing the first downloadable build, and what changed.

| he said | what changed | undo |
|---|---|---|
| "the older Magic trees", "the research tree, not just the magic tree, is still shown in the old one" | A new game starts on **Research: Two tracks** (it was Short). The guided first games play it too. Short and Deep are still in the picker, and an old save keeps the tree it began with. | `ui/new_game_screen.gd`, `research_picker.select(2)`; `rules/first_game_setup.gd`, the two lines in `config` |
| the same | The Magic tab on a new tree was today's tree greyed out, with its prices and lines. It is now a book: what each spell does, and "Known" or the step that teaches it. | `ui/magic_view.gd` `_as_page` |
| found on the way | The first games have no magic, so a step that only teaches a spell said "Teaches Sunlance" and gave nothing. There it says "Opens the road" and why. | `ui/path_view.gd`, `DeepResearch.only_spells` |
| the wax "looks kind of static and out of place" | The candles light it: bright beside a flame, dim away from it, a shadow on the map, a slow waver (still under reduced motion). The drip on opening is as it was: he likes it. | `ui/skin/skin_box.gd`, `_piece` and the `WAX_` constants |
| "themed music for each faction" | Six themes, two takes each, in `review/faction_music_1230`, and one more of each from ElevenLabs. The game plays `music/{map,battle}_<faction>.mp3` once a file is there, the shared theme until then. | nothing is installed |
| more to mandates and leaders, "do some research on it" | `docs/design-notes/leaders-1230.md`: a report and three designs. Nothing built. | |
| "there's no easy way" to move units to the garrison or another army; "like Dominions", "a little cleaner" | **Army setup** (T, or the button on an army's card or a province's): every group in the province as a row, big portraits by kind. Click or drag fighters, Move here; drag a leader to swap. Undo, and March from the row. | `ui/army_setup.gd`; the buttons in `ui/cards/` |
| "wasted space at the top of the army panel" | The card no longer keeps a gap for what a hover says. | `ui/cards/card_base.gd` |
| "we should probably be calculating army value" | One measured value behind every strength shown: `docs/design-notes/army-value-1230.md`. | `rules/army_value.gd` |
| main and battle theme "on top of each other", "a sliding scale" | The game can do it, and three demos are ready to hear: `docs/design-notes/faction-music-1230.md`. | nothing is installed |
| the commander art he picked | Nine portraits and the figures are in the game. The Wick-Trimmer with his shears over the shoulder waits for a pick. | `assets/portraits`, `assets/_concept` |
| units need a commander to move; faction leaders lead troops | Units march only under a commander or your ruler, and the ruler can lead an army that has no commander. On for new games with hired commanders and the guided games. The computer plays by it. How, why and what it measured: `docs/cloud-run-1230-ledmarch.md`. | `out["led_march"] = true` in `ui/new_game_screen.gd` (twice) and `rules/first_game_setup.gd` |
| 3D models of the commanders | The standing models are made from the figures he picked, with two pictures of each other pose to pick from: `review/commander_models_1230`. | nothing is installed |

Earlier the same day (f63fc718, 37ee26e3): `band_waits` and `sweep_bands` are off, and the computer finishes a win by land that is
within reach. The balance check of that second rule finished three maps of four
before the rules it measured changed the same evening (30 games each, without hired commanders; in the ledger): Crown / Clans / Candlewake
won 10 / 8 / 12 on Noonfork, 14 / 7 / 9 on High Noon and 17 / 1 / 11 on the Long March. The Clans' one win in 30 there is the thing to watch.

**Balance on record for the new default** (60 games of three each, before today): Short 38 / 37 / 23 % for Crown / Clans / Candlewake,
Two tracks 32 / 32 / 35 %, the same length. Two tracks on Noonfork had fewer fights between rivals: watch that.

**Balance with everything of today in it** (leaders, two tracks, the closing rule; 30 games of three a map; ledger code `39cf61666808`):

| map | Crown | Clans | Candlewake | middle length | hit the turn cap |
|---|---|---|---|---|---|
| Noonfork | 40 % | 23 % | 23 % | 30.5 turns | 4 |
| High Noon | 40 % | 20 % | 30 % | 36.5 | 3 |
| Long March (one draw) | 47 % | 13 % | 27 % | 34 | 3 |

No game broke. Of 90 games, 79 had a winner, one was drawn and ten hit the cap: Crown 38, Clans 17, Candlewake 24. The Crown leads on all
three maps and the Clans are behind on all three. If the three were even, a Clans total that low would come up about 1 time in 65, and a
Crown total that high about 1 in 200, so it is probably real. It doesn't look new: the same three maps before hired commanders and the
leader rule gave Crown 41, Clans 16, Candlewake 32 of 89. What changed is the Candlewake, down by eight, and ten games at the cap where there was one.
That earlier run was on the short trees (its ledger rows carry no `oath_track`), so three things changed between the two at once: the trees, the
hired commanders and the leader rule. It can't say which of them moved the Candlewake, or the cap. In the 90 games on the new trees the
three computers climb at the same speed: 8 to 9 steps each by turn 20, 12 to 14 by turn 30, of 28.
Nothing was retuned: it is the next thing to look at, with him.

**The full suite** (48 groups, on the merge 9fa12caf) found six files with failures. One was a real crash: hovering a province while the army
card was short of room could close the game. All six are mended and pass, and all 807 scripts compile.

**Not checked:** the Windows build has not run on Windows from here, nor the Mac one on a Mac. Nobody has listened to the music. The wax was
looked at in a small scene of its own, not in a played game.

playtest: start a First game and press Research; start a New game with the Candlewake, open the menu, then Research and its Magic tab.
