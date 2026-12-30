# 30 December: played by Alex, changed the same evening

Branch `claude/determined-einstein-6f5sop`. What Alex said while playing the first downloadable build, and what changed.

| he said | what changed | undo |
|---|---|---|
| "the older Magic trees", "the research tree, not just the magic tree, is still shown in the old one" | A new game starts on **Research: Two tracks** (it was Short). The guided first games play it too. Short and Deep are still in the picker, and an old save keeps the tree it began with. | `ui/new_game_screen.gd`, `research_picker.select(2)`; `rules/first_game_setup.gd`, the two lines in `config` |
| the same | The Magic tab on a new tree was today's tree greyed out, with its prices and lines. It is now a book: what each spell does, and "Known" or the step that teaches it. | `ui/magic_view.gd` `_as_page` |
| found on the way | The first games have no magic, so a step that only teaches a spell said "Teaches Sunlance" and gave nothing. There it says "Opens the road" and why. | `ui/path_view.gd`, `DeepResearch.only_spells` |
| the wax "looks kind of static and out of place" | The candles light it: bright beside a flame, dim away from it, a shadow on the map, a slow waver (still under reduced motion). The drip on opening is as it was: he likes it. | `ui/skin/skin_box.gd`, `_piece` and the `WAX_` constants |
| "themed music for each faction" | Six themes, two takes each, in `review/faction_music_1230`. The game plays `music/{map,battle}_<faction>.mp3` once a file is there, the shared theme until then. | nothing is installed |
| "art for all of the new commander models" | Nine portraits and nine figures, two takes each, in `review/commanders_1230`. Models wait for his pick. | nothing is installed |
| more to mandates and leaders, "do some research on it" | `docs/design-notes/leaders-1230.md`: a report and three designs. Nothing built. | |
| units need a commander to move; faction leaders lead troops | On its own branch, see `docs/cloud-run-1230-ledmarch.md` once it is merged. | |

Earlier the same day (f63fc718, 37ee26e3): `band_waits` and `sweep_bands` are off, and the computer finishes a win by land that is
within reach. The balance check of that second rule (120 games) was **stopped unfinished**: the rules it measured changed the same
evening. One check of the whole comes after the commander rule is in.

**Balance on record for the new default** (60 games of three each, before today): Short 38 / 37 / 23 % for Crown / Clans / Candlewake,
Two tracks 32 / 32 / 35 %, the same length. Two tracks on Noonfork had fewer fights between rivals: watch that.

**Not checked:** the Windows build has not run on Windows from here, nor the Mac one on a Mac. Nobody has listened to the music. The wax was
looked at in a small scene of its own, not in a played game.

playtest: start a First game and press Research; start a New game with the Candlewake, open the menu, then Research and its Magic tab.
