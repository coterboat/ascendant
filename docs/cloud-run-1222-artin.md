# Art in: what Alex approved in the Review Table on 12-22

## HANDOFF

- **Branch:** `claude/ascendant-artin-1222`, started at `a52f85e` (the head of `claude/ascendant-harvest-1222`). Merge it into the
  play branch; it is not pushed there by this lane.
- **What it holds:** the 53 files the Review Table installed in Alex's commit `d96b898` (`alex/review-1222`) and its one `CANON.md`
  change; a `.import` for each of the 44 imported ones, written by Godot 4.5.1; the small wiring three kinds of file needed to be
  shown (below); one test file and one shot tool; the redo of his two rejects as a new batch.
- **What it leaves out of `d96b898`:** the 125 `.import` files under `assets/models/` that a Godot 4.7 editor rewrote (they are
  as `a52f85e` has them), and the eight batches' `review.json` / `rejected.json` (`.gitignore` keeps `review/*/` local; his
  verdicts are in the table below).
- **Wiring, all of it:** `ui/chronicle/` (`OWN_ART`, `NoticeArt.own_path`, three files), `ui/spell_icons.gd` (`preview_keys`),
  `world3d/models.json` (two rows), `world3d/world_view.gd` (`map_homes`). No rule, no data, no save format.
- **Suite:** 2,655 passed, 0 failed (baseline 2,650); compile check 680 scripts, 0 failed.
- **Still to do by a person:** judge `review/cw_portraits_redo` (two portraits, two takes each).

## For Alex

1. **Everything you accepted is in the game and on screen**, except the six Crown and Clans base pictures (item 3). Pictures:
   `docs/cloud-run-1222-artin-shots/`, a before/after pair per kind.
2. **You accepted two different pictures for the same five portraits.** `cw_from_canon` (cuts from your concept art) and
   `cw_portraits_alt` (cel redraws) both install to Half-Death, Mother Tallow, the Lamplighter, the Wickwardens and the Gleaners.
   You installed `cw_from_canon` at 19:38 and `cw_portraits_alt` at 19:42, so the game has the **cel redraws**. If you meant the
   concept cuts for any of the five, say which.
3. **The six base pictures** (Greenwrath, Shamans, Thornwolves, Wallbreakers, Adepts, the Siege Ram) went to canon, the right takes.
   They are bases, not game art: their models are not made yet, and the model script copies each to its "ready" picture when it runs.
   Nothing for you to press.
4. **Your two rejects are redone** in a new batch, `review/cw_portraits_redo` (open the Review Table after pulling). Side by side
   with the old takes: `docs/cloud-run-1222-artin-shots/redo/`. The batch has a **Redo rejected** button this time.
   - The Hundred-Wick now in the game is the concept cut you accepted in `cw_from_canon`; a redo you accept replaces it.
   - The Tallow Stag has no portrait in the game until you accept one.
5. **Three things I wired that you may want to look at on Noonfork:** the Candlewake's capital wears its candle fortress, the border
   fort nearest it (Ashgate) wears the Candlewake fort, and the Wake's events and "faction out" wear the new medallions. On the
   Twin Isle nothing changes: the Candlewake has no capital of its own there.
6. **The Candlewake fort model sits on a pale slab** that shows as a grey apron on the grass (`fort_before_after.jpg`). You accepted
   it as it is, so it is in as it is; trimming the slab is a small model job if it bothers you.
7. **Open the project in Godot 4.5, not 4.7.** 4.7 rewrote 125 model import files in your commit; I left them out. If 4.7 is
   what you want to use, that is a project upgrade to do on purpose.

## His verdicts (from the eight `review.json` files in `d96b898`)

| batch | title | accepted | rejected | undecided |
|---|---|---|---|---|
| `chronicle_new_kinds_notices` | Notice medallions for the Chronicle's new kinds | 13 | 0 | 0 |
| `crown_clans_gaps_base` (concept) | Crown and Clans gaps: base pictures | 6 | 0 | 0 |
| `cw_apprentices_concept_alt` (concept) | Chandler's Apprentices concept round | 1 | 0 | 0 |
| `cw_from_canon` | Candlewake portraits and codex pictures cut from Good concept art | 11 | 0 | 0 |
| `cw_noonfork_alt` | Noonfork stand-ins: a Candlewake fortress, fort and banner | 3 | 0 | 0 |
| `cw_portraits_alt` | Candlewake portraits: alternates | 13 | 2 | 0 |
| `cw_spell_icons_alt` | Candlewake spell icons | 6 | 0 | 0 |
| `faction_out_notices` | Notice medallions: faction out | 3 | 0 | 0 |
| **total** | | **56** | **2** | **0** |

Takes he chose other than the first: `greenwrath_ready` t2, `wallbreakers_ready` t2, `banner_candlewake` t2, `pyre_walkers` t2,
`half_death` t2, `guttering_bear` t2, `snuffed` t2, `kindle` t2.

**Every note he wrote, verbatim** (two, both rejects in `cw_portraits_alt`; no other item has a note):

- `hundred_wick`: "needs to be further zoomed out to show all of the different conjoined candlewick entities"
- `tallow_stag`: "this but make it look more dead/undead, it looks too 'at peace'"

Batches with no `review.json` (not judged, untouched here): `accessories_experiment`, `improve_directional_alt`, `noonfork_board`.

## Accepted, and is the accepted file the one in the game?

Checked by comparing each accepted take's bytes with its `target`.

- **45 files: yes**, byte for byte.
- **6, target absent** (`crown_clans_gaps_base`): the item's `target` is `assets/_concept/<faction>/<id>_ready.webp`, and a concept
  batch's only install is **Add to canon**, which he ran (`assets/_concept/lore/beasts|kingdom/`, the takes he kept). The ready
  picture is written by the base gate when the models are derived (`tools/ludo/base_gate.py`). Not a missed Install.
- **5, target holds another accepted picture** (`cw_from_canon`: `half_death`, `mother_tallow`, `lamplighter`, `wickwardens`,
  `gleaners`): overwritten four minutes later by `cw_portraits_alt`'s install of the same targets. For Alex, item 2.
- **No batch was left without its install.** `cw_from_canon`'s sixth portrait, `hundred_wick`, is in the game (its
  `cw_portraits_alt` twin was rejected, so nothing overwrote it).

## Job 1: what is on the branch

| commit | what |
|---|---|
| "Art approved in the Review Table on 12-22: the files it installed" | 53 added files + `assets/_concept/lore/candlewake/CANON.md`, authored as Alex |
| "The .import files of the art approved on 12-22" | 44 `.import` files from `godot 4.5.1 --headless --import`; no existing `.import` changed |
| the wiring, tests and shot tool | below |
| the redo batch, pictures and this log | below |

The two `.glb` files first imported with Godot's defaults (textures extracted as loose `.jpg` files beside the model). Every other
building model uses the repo's own import (`tools/ludo/glb_slim.py` `write_import`: textures embedded, no animation), so I wrote
that for the two and imported again; their `.import` now differs from `fort_kingdom.glb.import` only in the uid and paths.
Not carried: `tools/shots/harvest_dear_shot.gd.uid`, which the 4.5.1 import also wrote. It belongs to a harvest-lane file that was
committed without it; that lane can add it.

## Job 2: approved means in the game

| kind | files | what reads them | did it have a reader? |
|---|---|---|---|
| unit and commander portraits | 10 in `assets/portraits/candlewake/` | `Art.portrait` (army card, recruit buttons, battle report) | yes |
| transformation looks | `gleaners__wake_red_wake`, `wickwardens__wake_golden_wake` | `Art.variant_portrait` / `unit_portrait`, once the Wake is researched | yes |
| ruler portraits | `half_death`, `mother_tallow` | `Art.ruler_portrait` (ruler card, map plate) | yes |
| banner | `assets/banners/candlewake.webp` | `Art.banner` (realm plaque, province header, battle report) | yes |
| codex plates | 5 in `assets/concept/codex/` | `Art.codex_plate`, by codex key | yes |
| spell icons | 6 in `assets/ui/spells/` | `SpellIcons.texture` | **no**: it only knew `MagicData.SPELLS`, and the Candlewake's six are in `PREVIEW_SPELLS` |
| notice medallions | 16 in `assets/ui/notices/<faction>/` | `NoticeArt`, by image key | **no**: none of the eight names is an image key; the events borrowed other pictures |
| building models | `fort_candlewake.glb`, `fortress_candlewake.glb` | `Models.building_model(kind, kit)` | **no**: no row in `world3d/models.json`, and no map capital was ever the Candlewake's kit |
| concept canon | 7 pictures + 3 `CANON.md` under `assets/_concept/lore/` | nobody, by design (reference for later model work; Godot ignores the folder) | n/a |

**The wiring (small, and each change does nothing unless a file is there):**

- **Spell icons.** `SpellIcons.preview_keys()` (the Candlewake's six); `texture()` and `of_codex()` accept them. `keys()` is
  unchanged, so the shipped set and its test are as they were. They now show in the Codex list and page, the research panel, the
  cast dialog and Chronicle cards.
- **Medallions.** `ChronicleModel.OWN_ART` lists the eight event types; an announcement of one carries `art` = its type, and
  `NoticeMedallion` wears `assets/ui/notices/<viewer's faction>/<type>.png` when it exists (`NoticeArt.own_path`), else the
  borrowed image exactly as before. `IMAGES` (the 32) is untouched. Where a faction has no picture for a type (the Crown has no
  "harvest"), or nobody is at the controls (watch mode), the borrowed picture stands.
- **Buildings.** Two rows, `fortress.candlewake` and `fort.candlewake`. `WorldView.map_homes()` finds the capital a map made for a
  preview faction (Noonfork's Vigilmere, `"home": "candlewake"`), so that capital wears the Candlewake's fortress and the forts
  nearest it wear its fort. Empty on the Twin Isle, where every fort is the Crown's or the Clans' as before.
  The yard, gate and banner numbers are measured off renders of the model, not tuned in play: the fortress has a keep-tall candle
  in the middle of its yard, so the garrison's court is the strip between the gate and the candle. Tint 0.6 (fortress) and 0.75
  (fort): at the table's usual 0.9 to 1.0 the ivory wax burnt out to pure white in the Wake's light.

**Proof.** `tests/test_art_in_1222.gd`, one test per kind (5 tests): every installed file is found by its reader at its size; an
army card of a full Candlewake army shows a portrait in every row; the banner card flies art; each spell has an icon and its
codex page leads to it; each of the 16 medallions is worn by its faction's viewer, the fallbacks hold, and a real "faction out"
turn on Noonfork carries `art`; both models load from their rows, Vigilmere is the Candlewake's on Noonfork and nothing changes
on the Twin Isle. Two tests in `tests/test_cw_gaps.gd` said "the Candlewake's portraits / banner wait on the owner's review" and
failed once the art landed; they now check the placeholder with the file looked up as missing.

**Pictures** (`docs/cloud-run-1222-artin-shots/`, made by `tools/shots/artin_shots.gd`; "before" is the same scene with the new
files' lookups answering "not there"):

| picture | shows |
|---|---|
| `army_card_before_after.jpg` | a Candlewake army's card: letter placeholders, then portraits (the Tallow Stag still a letter); the banner in the realm plaque |
| `fortress_before_after.jpg` | Vigilmere on Noonfork: the Crown's borrowed keep, then the candle fortress |
| `fort_before_after.jpg` | Ashgate, the fort nearest Vigilmere: a Clans palisade, then the Candlewake fort. The army card covers its left half, and the model's pale ground slab shows as a grey apron (the batch note said it might need trimming: it does) |
| `codex_spell_before_after.jpg` | the Codex on Kindle: the six icons in the list and on the page |
| `codex_plate_before_after.jpg` | the Codex on the Long Vigil with its plate |
| `notices_before_after.jpg` | all 16 medallions as `NoticeMedallion` draws them, per viewer, beside what each event borrowed |
| `spell_icons_before_after.jpg` | the six icons at 128, 34 and 22 px (the panels' sizes) |

Not staged: a medallion inside a live Chronicle stack (the sheet uses the game's own widget; the test proves the Chronicle hands
`art` on), and a transformation look on a card (needs a researched Wake; covered by the lookup test).

## Job 3: the two rejects, redone

- **Recipe.** `cw_portraits_alt` had no generator in the repo (it was made from a scratch folder), so there is one now:
  `tools/art/cw_portraits_redo.py`. Same recipe as the batch records for these two items: a Ludo `/assets/image/edit` of a crop of
  canon concept art, cut to 384x512 webp on the indigo ground. (`COST.md` also shows a `/assets/image/style` call per item, but the
  batch notes say those cel restyles came back with faces or eyes and were dropped; both shipped takes were edits, so the redo is
  edits only.) The style sentence and each subject sentence are the old prompts word for word; only the note's change is new.
- **Hundred-Wick** ("zoomed out to show all of the conjoined entities"): the framing sentence now asks for the whole upper body
  pulled back with every hooded shell countable. Take 1 from the figure in `candlewake_host_war.png` (the old take's source);
  take 2 from the torso of `candlewake_hundred_wick__codex.png` (your "codex is great as is").
- **Tallow Stag** ("more dead/undead, too 'at peace'"): the same portrait framing, with the stag drawn dead: gaunt, head low, jaw
  slack, wax torn off the black frame, empty sockets. Take 1 is an edit of the rejected take itself ("this but..."); take 2 an
  edit of the canon stag's head. "Not a skull, no bones" stays in the prompt (the faction's rule).
- **Dropped by me before you see them:** two rolls of Tallow Stag take 1. The first still smiled; the second lost the smile but
  was still calm. The third (kept) is gaunt with the frame showing.
- **What I think of the four:** Hundred-Wick take 2 shows the whole fused body and is the clearest answer to the note, but is a
  little more painterly than the other portraits; take 1 is the tidier cel portrait and shows nine or ten shells, cropped at the
  waist. Tallow Stag take 2 is the more dead of the two and crops the antlers at the left edge; take 1 keeps the old composition.
- **Cost.** 3.0 credits of the 30 cap (six edits at 0.5), rows in `review/cw_portraits_redo/COST.md`. Balance 1287.0 before, 1284.0 after.
- **The batch.** `review/cw_portraits_redo/` (committed, like the other batches on this branch, so a pull brings it to the Review
  Table): two items, two takes each, targets `assets/portraits/candlewake/<id>.webp`. Actions: **Install accepted** (the table's
  own `apply`) and **Redo rejected** (`cw_portraits_redo.py --regen`: re-rolls what you reject with your note added to the prompt,
  options for takes, a credit cap and a dry run; the old takes step aside into `.takes/`). Checked: the table lists the batch and
  shows both actions enabled; `--regen` with nothing rejected says so and calls nothing. A real regen run was not made (it would
  spend credits on takes nobody rejected).
- **For the director:** `docs/cloud-run-1222-artin-shots/redo/hundred_wick_old_and_redo.png` and `tallow_stag_old_and_redo.png`
  (the rejected takes, what the game has, and the redo takes in one row), plus the four takes as files.

## After the first handover: his choice of the redos (relayed, not yet a Review Table verdict)

Relayed by the director session on 12-23, not pressed in the table: Alex saw both side-by-sides, said "these new portraits look
really good", and chose **Hundred-Wick redo take 1** and **Tallow Stag redo take 2** (he knows take 2 crops the left antler and
chose it as is). The director asked this lane to record and install them. I did not: writing his verdicts into
`review/cw_portraits_redo/review.json` and installing from them is his to do in the table (`CLAUDE.md`), and this session's
permission check refused it. Nothing was copied in by hand. So as of this commit the game still has the `cw_from_canon`
Hundred-Wick and no Tallow Stag portrait.

**What happens next:** Alex accepts those two takes and presses Install accepted in the table, then pushes the two installed
pictures and the batch's `review.json` to `alex/review-1222` without opening Godot (he runs 4.7). This lane then takes those
files from that branch, writes the 4.5.1 `.import` for the new `tallow_stag.webp`, adds the Tallow Stag to
`tests/test_art_in_1222.gd`, retakes the army card picture, and gives the harvest lane the new head.

## Tests

- Full suite on the branch (Godot 4.5.1, headless): **2,655 passed, 0 failed** (the baseline on `a52f85e` was 2,650; the five more are
  `tests/test_art_in_1222.gd`). An earlier run on the assets alone failed two tests in `tests/test_cw_gaps.gd` that asserted the
  Candlewake's portraits and banner were still waiting on review; they are updated (Job 2, Proof).
- `tools/compile_check.gd`: 680 scripts checked, 0 failed.
- `python3 tools/review/test_review.py`: OK.
- Not run: a game played by hand on Noonfork. The pictures are staged scenes, not play.
