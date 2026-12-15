# What the three-faction MVP could show next (art lane concepts, 12-10)

Five ideas drawn from newcomer round 6 and the open calls in `docs/cloud-run-1209.md`. Each has one concept picture made with
Ludo image generation (cel-shaded, 1344x768, 0.5-1.0 credits each, counted in the art lane's allowance). The pictures are mood
pieces for a decision, not proposed game art: none is in a review batch, and none should be read as a Candlewake base (the base
batch, ASC-CW-BASE, is still waiting for the owner).

**Already being built (12-10):** a fog-true standings view for a game of three (idea 1, as round 6's fix; lane board) and a
first-turn Candlewake card (idea 5, text only, no new art; lane teach). The pictures stay as direction.

Ideas marked **Question for the owner** add or change a system; the rest are presentation of what the rules already do.

---

## 1. The three-way picture: who is winning, and who is fighting whom

![Three factions on one war table](three_way_table.jpg)

**Question for the owner** (a new panel and a standings rule). Round 6's tester said a game of three "felt like 2 against 1" and
never knew who was ahead or whether the two computers were at war with each other. A standings strip on the map screen would show
each faction's land, income and strength at a glance, and the rivalry lines the turn already knows: which pairs fought this turn and
where. Hovering a faction breaks each number down, as every other number in the game does.

**What it would need:** a pure rules function for the standings (land, income, visible strength under fog) with tests; the strip and
its tooltips; a rivalry marker on the map for battles between two rivals; a codex line on how a game of three is won. No new art
beyond three small faction emblems (the Candlewake's would wait on its banner, see the `cw_noonfork_alt` batch).

## 2. The Long Vigil musters: the Candlewake capital as a place

![The Long Vigil at dusk, the host shuffling out](vigil_muster.jpg)

Presentation only. On Noonfork the Candlewake capital still wears the Crown's or the Clans' fortress, and the director's note says
it keeps that look until its own fort kit is judged. A Long Vigil of melted candle towers, with new recruits shuffling out of the
gate as an uneven crowd on the turn they are raised (CANDLEWAKE §10, "the dead shuffle out of the Vigil's mouth in no order"), would
make the third faction's home read on the board.

**What it would need:** the owner's verdict on the Candlewake base (ASC-CW-BASE) first; then the fortress model (an alternate is in
`review/cw_noonfork_alt/`), its row in `assets/models/models.json`, and a short muster motion for recruits leaving a capital.

## 3. The lines meet: battles where the armies touch

![Two battle lines meeting](lines_meet.jpg)

**Question for the owner** (whether formations may move during playback). Round 4's "two blobs, nothing touching" is still open: the
playback has a step forward and a lunge but no approach. A "close to contact" walk in the first round, with the front ranks meeting,
would make the battle worth watching without changing its outcome (the rules resolve first; the playback only shows them).

**What it would need:** the owner's call on formation movement in playback; a march-to-contact clip per figure (the rigged,
equipped Spearmen and Tuskers in `review/improve_directional_alt/` are a probe of what a rig would give); impact timing tied to the
resolver's first-round hits.

## 4. Candlebeasts of the fallen: a wax Thornmane where the Clans fell

![A wax beast poured in a fallen Clans camp](wax_thornmane.jpg)

**Question for the owner** (a new recruit rule). CANDLEWAKE §4.5 parks "a form for each faction's dead land". In a game of three,
when the Clans go out, a Deep Wake province that was theirs could pour a wax Thornmane: the Wake remembering the dead faction's shape.
It gives "faction out" a lasting mark on the map and a reason to fight over a fallen rival's land.

**What it would need:** a design note (stats reusing an existing trait, as the three shipped candlebeasts do), the recruit gate
("poured where the Clans fell, at Deep Wake"), its tooltip and codex line; art only after the Candlewake base and the candlebeast
bases are judged.

## 5. The first night: teaching the Candlewake in one place

![Mother Tallow showing a wax figure the spreading Wake](first_night.jpg)

Presentation of existing rules. Round 6's top complaint: flame, the Wake, harbours and how to get a caster were taught in fragments
over forty turns. A first-turn primer card for the Candlewake, illustrated, in four short panels (what flame does in a fight; how it
rises and gutters; the Wake spreading to Deep Wake; Chandler's Apprentices and the rituals), each linking to its codex page, would
put that up front. The picture shows the framing: Mother Tallow teaching, the Wake as a lilac stain on the map.

**What it would need:** the four texts (from the codex entries that already exist), a primer panel shown once per faction per game,
four codex plates (`assets/concept/codex/<key>.webp`, 768x768) made after the base is judged.
