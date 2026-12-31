#!/usr/bin/env python3
"""asc-3d-landmarks (12-31): a 3D model for each landmark that stands on the board (data/landmarks.gd), made from its accepted picture
(review/landmarks), and the Crown's landmark, the Reliquary: three takes of its picture and its model. The driver is
asc_3d_factions.py's; this holds the prompts and keeps every take in review/landmark_models_1231 for the Review Table.

The accepted pictures are round scenes under a sky, which image-to-3D would press into a plaque, so each is first redrawn as one
object on plain grey (stage "concepts", two takes from one call), and the model is made from the better of the two (`use`).

    python3 tools/ludo/asc_3d_landmarks.py manifest | cost | account
    python3 tools/ludo/asc_3d_landmarks.py run pictures | run concepts [--only id] | run models [--only id]
    python3 tools/ludo/asc_3d_landmarks.py run again           # a second concept where the first model was weak
    python3 tools/ludo/asc_3d_landmarks.py use | use2 <id> c1|c2|b_c1|b_c2   # what model take 1 (take 2) is made from (not a verdict)
    python3 tools/ludo/asc_3d_landmarks.py take <id> 1|2       # which model take the game stands in (not a verdict)
    python3 tools/ludo/asc_3d_landmarks.py install [<id> ...]  # slim the stand-ins into assets/models/landmarks/
    python3 tools/ludo/asc_3d_landmarks_batch.py              # writes the batch for the Review Table, and COST.md
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import asc_3d_factions as f  # noqa: E402
import glb_slim  # noqa: E402

BATCH = "landmark_models_1231"
f.BATCH, f.RID, f.CAP = "asc-3d-landmarks", "asclm3d", 400.0
f.MANIFEST = os.path.join(HERE, "batches", f.BATCH + ".json")
f.LEDGER = os.path.join(f.ROOT, "review", BATCH, "ledger.jsonl")
f.PIC_CAND = "review/%s/pictures" % BATCH
f.GLB_CAND = "review/%s/raw" % BATCH      # what Ludo sent, gitignored; the slimmed takes are in models/
MODELS = "review/%s/models" % BATCH
GAME = "assets/models/landmarks"
FACES, TEX = 7000, 1024

## The style line of the accepted landmark pictures, word for word (tools/ludo/batches/asc-landmarks.json).
MEDALLION = ("Round notice medallion painting for a fantasy strategy game in a bright cel look: the subject large in the centre in "
             "front of a bright sky with one low hill, thick clean dark outline, flat saturated colours with one hard shadow tone and "
             "one highlight tone, square, the painting running to every edge, the outer edge kept plain sky, no ring, no border, no "
             "frame, no text, no letters, no badge. Subject: ")
NOON = " Setting: a warm golden-hour sky, the sun low and held still."
RELIQUARY = [
    "the Reliquary: a small white limestone chapel with a steep blue cone roof and gold trim standing in a field of ripe golden wheat, its "
    "wide arched front open, and inside on a stone stand a sunstone relic glowing warm gold." + NOON,
    "the Reliquary: a round open shrine of six white limestone columns under a blue domed roof with a gold sun on top, a golden glowing "
    "sunstone set on a stone plinth in the middle, sheaves of golden wheat laid at its steps." + NOON,
    "the Reliquary: a squat white stone shrine-house like a great stone casket with a pitched blue tile roof and gold corner posts, a round "
    "window of glowing amber sunstone over its door, ploughed fields and golden wheat around it." + NOON,
]

## One object on plain grey, for image-to-3D (asc_3d_factions.py's C-prop block, for a landmark).
OBJECT = ("Redraw the subject of this picture as one tabletop terrain model for a 3D model: %s. Everything stands together on one low round "
          "mound of grass and earth with a rough natural rim. The same colours and the same bold dark outline as this picture, chunky "
          "simplified shapes with every part thick and solid, a bold clear silhouette, flat saturated colours with one soft shadow tone, "
          "matte painted finish, even soft studio light, three-quarter view from a little above, the whole piece centred with clear space "
          "on every side, plain flat light grey background.")
THINGS = {
    "noonmark": "one tall cracked grey stone pillar standing on the top of the mound, a thick solid ribbon of pale golden light winding "
                "once around it from its foot to above its top, and a pale glowing path of the same light running down the mound from its foot",
    "halfway": "one great steep mountain of brown and green rock whose top third is missing, cut off flat, and over the cut a thick solid "
               "frame of glowing pale gold bars drawing the outline of the missing peak",
    "counting_stones": "a ring of nine tall weathered grey standing stones with an open grassy middle, each stone with a row of carved tally notches",
    "moot_ground": "a round trampled forest clearing with a great flat grey speaking-stone in the middle, four stout wooden poles around it "
                   "each topped with a big pair of pale antlers and a green fern garland, and three thick old oak trees standing close behind",
    "barrowfield": "four low rounded grassy burial mounds close together, a grey slab marker stone standing on each, and on the front mound "
                   "one thick candle with a single big pale lilac flame, small thick candle stubs on the others",
    "noonstone": "a round dug pit with a high rim of brown earth, a big rounded egg-shaped stone lying in it that glows warm gold through a "
                 "crack, and two thick-handled spades standing in the earth beside it",
    "elk_run": "three great brown elk with thick chunky antlers walking in single file along a narrow winding dirt trail, big golden-green "
               "ferns on both sides and two white birch trees behind them",
    "reliquary": "the small shrine of this picture, alone, with its glowing golden sunstone and low clumps of golden wheat close around its walls",
}
IDS = list(THINGS)
## A second concept where the first model was weak (thin leaves came back as shreds, the light as copper, the elk too small to read on the board).
AGAIN = {
    "moot_ground": "a round trampled earth clearing with one very large flat grey speaking-stone lying in the middle like a low table, and around it "
                   "five short stout wooden posts, each carrying one huge pair of thick pale antlers and a fat green fern garland wound round the post",
    "noonmark": "one tall thick pillar of light warm grey stone with bold cracks, standing on the top of the mound, a broad thick solid band of bright "
                "pale yellow light winding twice around it from its foot to above its top, and a broad bright pale yellow path of light running down the mound",
    "elk_run": "three big sturdy brown elk with very thick chunky antlers walking in single file along a pale dirt trail that crosses the mound, the elk "
               "filling most of the piece, with four clumps of thick simplified golden-green fern leaves low beside the trail",
}
## What the Reliquary's model is made from while no picture of it is picked: a stand-in (the owner's pick decides).
RELIQUARY_STANDIN = 2


## A third, for the Moot Ground alone: twice its antlers came back as stubs, so here they are the whole piece, and its model gets more faces.
THIRD = {
    "moot_ground": "one very large flat grey speaking-stone lying like a low table in the middle of a trampled earth clearing, and behind and beside it "
                   "three gigantic pairs of pale bone antlers as tall as trees, very thick with few short blunt points, each pair planted upright on a "
                   "short stout wooden stump wrapped in a fat green fern garland",
}


def used(lm, take):
    """The concept picture a model take is made from: "c1", "c2", or "b_c1", "b_c2" of the second round."""
    st = f.load_state()
    return st.get({1: "use", 2: "use2", 3: "use3"}[take], {}).get(lm, "c%d" % take)


def rows():
    out = []
    for k, text in enumerate(RELIQUARY):
        out.append(dict(id="pic_reliquary_take%d" % (k + 1), stage="pictures", kind="image", unit="reliquary", group="pictures", n=1,
                        prompt=MEDALLION + text))
    for lm in IDS:
        src = "review/landmarks/landmark/%s.webp" % lm if lm != "reliquary" else "%s/reliquary_take%d_c1.webp" % (f.PIC_CAND, RELIQUARY_STANDIN)
        out.append(dict(id="pic_%s" % lm, stage="concepts", kind="edit", unit=lm, group="concepts", n=2, from_file=src, prompt=OBJECT % THINGS[lm]))
        if lm in AGAIN:
            out.append(dict(id="pic_%s_b" % lm, stage="again", kind="edit", unit=lm, group="concepts", n=2, from_file=src, prompt=OBJECT % AGAIN[lm]))
        if lm in THIRD:
            out.append(dict(id="pic_%s_c" % lm, stage="third", kind="edit", unit=lm, group="concepts", n=2, from_file=src, prompt=OBJECT % THIRD[lm]))
        for t in (1, 2) + ((3,) if lm in THIRD else ()):  # take 2 of a model only where the first was weak: `run models --only <id>_t2`
            out.append(dict(id="model_%s_t%d" % (lm, t), stage="models", kind="model3d", unit=lm, group="models", faces=FACES if t < 3 else 2 * FACES, texture_size=TEX,
                            texture_type="pbr", from_file="%s/%s_%s.webp" % (f.PIC_CAND, lm, used(lm, t))))
    return out


_body_of, _write = f.body_of, f.write_manifest


def body_of(row):
    if row["stage"] == "pictures":  # exactly how the accepted ones were asked for (tools/ludo/ludo.py, kind "image")
        return "/assets/image", {"image_type": "art", "prompt": row["prompt"], "art_style": "Cel-Shaded", "perspective": "Any perspective",
                                 "aspect_ratio": "ar_1_1", "n": 1, "augment_prompt": False}
    return _body_of(row)


def write_manifest(state=None):
    man = _write(state)
    man["rid_prefix"] = f.RID
    man["note"] = "Written by tools/ludo/asc_3d_landmarks.py (which holds the prompts; edit it, not this file)."
    man["style"] = {"image": "", "art_style": "Cel-Shaded", "blocks": {"object": OBJECT, "medallion": MEDALLION}}
    with open(f.MANIFEST, "w") as fh:
        json.dump(man, fh, indent=1)
        fh.write("\n")
    return man


f.rows, f.body_of, f.write_manifest = rows, body_of, write_manifest


def install(ids):
    """The slimmed takes for the table, and take 1 (or `take`) of each into the game's folder with an import that embeds its texture."""
    state = f.load_state()
    for lm in ids or IDS:
        for t in (1, 2, 3):
            raw = os.path.join(f.ROOT, f.GLB_CAND, "%s_t%d.glb" % (lm, t))
            if not os.path.exists(raw):
                continue
            dst = os.path.join(f.ROOT, MODELS, "%s_t%d.glb" % (lm, t))
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            before, after = glb_slim.slim(raw, dst, 4, 512, True)
            print("%s take %d: %.2f MB -> %.2f MB" % (lm, t, before / 1e6, after / 1e6))
            if t == int(state.get("take", {}).get(lm, 1)):
                res = "%s/%s.glb" % (GAME, lm)
                os.makedirs(os.path.join(f.ROOT, GAME), exist_ok=True)
                with open(dst, "rb") as a, open(os.path.join(f.ROOT, res), "wb") as b:
                    b.write(a.read())
                glb_slim.write_import(res, f.ROOT)


def main(argv):
    if argv and argv[0] in ("use", "use2", "use3", "take"):
        state = f.load_state()
        state.setdefault(argv[0], {})[argv[1]] = int(argv[2]) if argv[0] == "take" else argv[2]
        write_manifest(state)
    elif argv and argv[0] == "install":
        install(argv[1:])
    else:
        os.makedirs(os.path.join(f.ROOT, "review", BATCH), exist_ok=True)
        f.main(argv)


if __name__ == "__main__":
    main(sys.argv[1:])
