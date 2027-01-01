#!/usr/bin/env python3
"""asc-3d-pillar (1 Jan): a 3D model for the Candlewake's pillar of wax (rules/wax_rules.gd), which until now was only a word on a
province's plate. Three ideas, each a picture and the model made from it, for the Review Table (review/wax_pillar_0101). The driver is
asc_3d_factions.py's.

    python3 tools/ludo/asc_3d_pillar.py manifest | cost | account
    python3 tools/ludo/asc_3d_pillar.py run pictures | run models
    python3 tools/ludo/asc_3d_pillar.py install 1|2|3   # slims every take for the table; the one named stands in the game (not a verdict)
    python3 tools/ludo/asc_3d_pillar.py batch           # writes batch.json
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import asc_3d_factions as f  # noqa: E402
import glb_slim  # noqa: E402

BATCH = "wax_pillar_0101"
f.BATCH, f.RID, f.CAP = "asc-3d-pillar", "ascpil3d", 60.0
f.MANIFEST = os.path.join(HERE, "batches", f.BATCH + ".json")
f.LEDGER = os.path.join(f.ROOT, "review", BATCH, "ledger.jsonl")
f.PIC_CAND = "review/%s/pictures" % BATCH
f.GLB_CAND = "review/%s/raw" % BATCH  # what Ludo sent, gitignored
MODELS = "review/%s/models" % BATCH
GAME = "assets/models/candlewake/wax_pillar.glb"

OBJECT = ("One tabletop terrain model for a fantasy strategy game, for a 3D model: %s. It rises from one low round spreading pool of hardened "
          "cream wax with a thick rounded rim. Chunky simplified shapes with every part thick and solid, a bold clear silhouette much taller "
          "than it is wide, bold dark outline, flat saturated colours with one soft shadow tone, matte painted finish, even soft studio light, "
          "three-quarter view from a little above, the whole piece centred with clear space on every side, plain flat light grey background. "
          "No text, no letters.")
TAKES = [
    ("the drowned column", "a huge thick pillar of dripping cream wax like a giant melted candle as tall as a tower, and half sunk in its sides, "
     "coated smooth in wax, a few soldiers' helmets, round shields, spear shafts and reaching gauntlets, and on its top one big solid pale lilac flame"),
    ("the braid", "three thick ropes of cream wax growing out of the ground and twisting around each other into one tall leaning spire, fat drips "
     "hanging from every turn, short candle stubs along the ropes, and on its tip one big solid pale lilac flame"),
    ("the candle altar", "a tall stepped tower of cream wax built up in four round tiers like a great melted wedding cake, thick drips running over "
     "every edge, fat candles with small solid pale lilac flames standing on the tiers, a dark hooded wax figure with folded hands at its heart, "
     "and on the very top one big solid pale lilac flame"),
]


def rows():
    out = []
    for k, (_name, text) in enumerate(TAKES, 1):
        out.append(dict(id="pic_wax_pillar_t%d" % k, stage="pictures", kind="image", unit="wax_pillar", group="pictures", n=1, prompt=OBJECT % text))
        out.append(dict(id="model_wax_pillar_t%d" % k, stage="models", kind="model3d", unit="wax_pillar", group="models", faces=7000, texture_size=1024,
                        texture_type="pbr", from_file="%s/wax_pillar_t%d_c1.webp" % (f.PIC_CAND, k)))
    return out


_body_of, _write = f.body_of, f.write_manifest


def body_of(row):
    if row["stage"] == "pictures":
        return "/assets/image", {"image_type": "art", "prompt": row["prompt"], "art_style": "Cel-Shaded", "perspective": "Any perspective",
                                 "aspect_ratio": "ar_1_1", "n": 1, "augment_prompt": False}
    return _body_of(row)


def write_manifest(state=None):
    man = _write(state)
    man["rid_prefix"] = f.RID
    man["note"] = "Written by tools/ludo/asc_3d_pillar.py (which holds the prompts; edit it, not this file)."
    man["style"] = {"image": "", "art_style": "Cel-Shaded", "blocks": {"object": OBJECT}}
    with open(f.MANIFEST, "w") as fh:
        json.dump(man, fh, indent=1)
        fh.write("\n")
    return man


f.rows, f.body_of, f.write_manifest = rows, body_of, write_manifest


def install(stand):
    for t in range(1, len(TAKES) + 1):
        raw = os.path.join(f.ROOT, f.GLB_CAND, "wax_pillar_t%d.glb" % t)
        if not os.path.exists(raw):
            continue
        dst = os.path.join(f.ROOT, MODELS, "wax_pillar_t%d.glb" % t)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        before, after = glb_slim.slim(raw, dst, 4, 512, True)
        print("take %d: %.2f MB -> %.2f MB" % (t, before / 1e6, after / 1e6))
        if t == stand:
            os.makedirs(os.path.dirname(os.path.join(f.ROOT, GAME)), exist_ok=True)
            with open(dst, "rb") as a, open(os.path.join(f.ROOT, GAME), "wb") as b:
                b.write(a.read())
            glb_slim.write_import(GAME, f.ROOT)


def batch(stand):
    def row(rid, kind, label, files, text, target, note):
        return {"id": rid, "kind": kind, "group": "pillar", "label": label, "file": files[0],
                "takes": [{"file": p, "label": "take %d" % (k + 2)} for k, p in enumerate(files[1:])], "text": text, "target": target,
                "meta": {"status": "candidate", "context": note}}
    d = os.path.join(f.ROOT, "review", BATCH)
    names = "; ".join("%d %s" % (k, n) for k, (n, _t) in enumerate(TAKES, 1))
    n = range(1, len(TAKES) + 1)
    items = [row("model_wax_pillar", "model", "The pillar of wax: the model", ["models/wax_pillar_t%d.glb" % t for t in n],
                 "Which one would you march across the map to break? " + names + ".", GAME, "Take %d is in the game as a stand-in, not a pick." % stand),
             row("pic_wax_pillar", "image", "The pillar of wax: the picture each was made from", ["pictures/wax_pillar_t%d_c1.webp" % t for t in n],
                 "The idea behind each model: " + names + ".", "", "Pick the model, not the picture, if they disagree.")]
    boards = [b for b in ["board/take%d.jpg" % t for t in n] if os.path.exists(os.path.join(d, b))]
    if boards:
        items.append(row("board_wax_pillar", "image", "The pillar of wax: each on the board", boards, "Seen from play height: does it read at once as theirs, and as something to break?",
                         "", "Take numbers match the models."))
    with open(os.path.join(d, "batch.json"), "w") as fh:
        json.dump({"batch": BATCH, "title": "The Candlewake's pillar of wax in 3D", "items": items}, fh, indent=1)
        fh.write("\n")


def main(argv):
    if argv and argv[0] in ("install", "batch"):
        (install if argv[0] == "install" else batch)(int(argv[1]) if len(argv) > 1 else 1)
    else:
        os.makedirs(os.path.join(f.ROOT, "review", BATCH), exist_ok=True)
        f.main(argv)


if __name__ == "__main__":
    main(sys.argv[1:])
