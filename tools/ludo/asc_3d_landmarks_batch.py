#!/usr/bin/env python3
"""Writes review/landmark_models_1231/batch.json and COST.md from what asc_3d_landmarks.py made: a row for each landmark's model with
every take, a row for the pictures each was made from, the Reliquary's three pictures, and a still of each model on the board (board/).
It records no verdict. The takes' pictures are saved again at a table's size the first time (Ludo's own are about 1 MB each)."""
import glob
import json
import os

from PIL import Image

import asc_3d_landmarks as c

D = os.path.join(c.f.ROOT, "review", c.BATCH)
LABEL = {"noonmark": "Noonmark", "halfway": "Halfway Mountain", "counting_stones": "Counting Stones", "moot_ground": "Old Moot Ground",
         "barrowfield": "Barrowfield", "noonstone": "Buried noonstone", "elk_run": "Elk-run", "reliquary": "Reliquary (the Crown's new landmark)"}
# One plain sentence a row: what to look for (seen by the one who made them; the pick is Alex's).
MODEL = {
    "noonmark": "Does the light read as light? Take 1's ribbon came out copper and floats clear of a dark pillar; take 2 has a paler stone and a fat gold band wound twice round it.",
    "halfway": "Do the gold bars read as the missing peak, or only as a bent frame stuck on a hill?",
    "counting_stones": "Nine stones with carved tallies: is it clearly a counting place and not just any stone circle?",
    "moot_ground": "Take 1 has the oaks, but their leaves are in shreds; take 2's antlers are stubs and its rim has holes; take 3 leaves out the oaks and puts three huge pairs of antlers behind the speaking-stone.",
    "barrowfield": "From the board's height, do these read as graves with a candle burning, or as bumps?",
    "noonstone": "Is it a stone being dug up, or an egg in a nest?",
    "elk_run": "Take 1 has birches and small elk; take 2 has no trees and elk big enough to see from the board's height.",
    "reliquary": "Does it look like the Crown's: old, holy and rich land around it? Made from picture take 2 while none is picked; another pick means another model.",
}
CONCEPT = {
    "noonmark": "Your picture redrawn as one object: 1 and 2 are the first round (model take 1 is made from 1), 3 and 4 a paler second round (model take 2 is made from 4).",
    "halfway": "Your picture redrawn as one object; the model is made from take 1, whose bars are solid.",
    "counting_stones": "Your picture redrawn as one object; the model is made from take 2, which has nine stones (take 1 has eleven).",
    "moot_ground": "Your picture redrawn three times over: with the oaks (1, 2), with six antler posts (3, 4), with three great antlers (5, 6).",
    "barrowfield": "Your picture redrawn as one object; the model is made from take 1, whose flame is larger.",
    "noonstone": "Your picture redrawn as one object; the model is made from take 1.",
    "elk_run": "Your picture redrawn as one object: with the birches (1, 2), then with bigger elk and no trees (3, 4).",
    "reliquary": "Picture take 2 redrawn as one object; the model is made from take 1.",
}
BOARD = "How it stands in the game now, close to: is it the right size beside the army, and does it belong on that ground?"
ROUNDS = ["c1", "c2", "b_c1", "b_c2", "c_c1", "c_c2"]


def shrink():
    for p in glob.glob(os.path.join(D, "pictures", "*.webp")):
        if os.path.getsize(p) > 400_000 and "_take" not in p:  # the Reliquary's three stay as made: the picked one goes in the game
            Image.open(p).convert("RGB").save(p, "webp", quality=88, method=6)


def rel(*names):
    return [n for n in names if os.path.exists(os.path.join(D, n))]


def takes(files):
    return [{"file": p, "label": "take %d" % (k + 2)} for k, p in enumerate(files[1:])]


def items():
    out = []
    pics = rel(*["pictures/reliquary_take%d_c1.webp" % k for k in (1, 2, 3)])
    out.append({"id": "pic_reliquary", "kind": "image", "group": "crown", "label": "The Reliquary: its picture", "file": pics[0], "takes": takes(pics),
                "text": "Which is the Crown's holy place: the cone-roofed chapel (1), the open shrine with the sunstone (2) or the stone casket-house (3)?",
                "target": "assets/ui/landmarks/reliquary.webp", "meta": {"status": "candidate", "context": "Take 2 is on the map as a stand-in, not a pick. The model is made from the one you pick."}})
    state = c.f.load_state()
    for lm in c.IDS:
        glbs = rel(*["models/%s_t%d.glb" % (lm, t) for t in (1, 2, 3)])
        if glbs:
            stands = int(state.get("take", {}).get(lm, 1))
            out.append({"id": "model_" + lm, "kind": "model", "group": "models", "label": LABEL[lm] + ": the model", "file": glbs[0], "takes": takes(glbs),
                        "text": MODEL[lm], "target": "%s/%s.glb" % (c.GAME, lm),
                        "meta": {"status": "candidate", "context": "Take %d stands in the game now, not as a pick." % stands}})
        for p in rel("board/%s.jpg" % lm):
            out.append({"id": "board_" + lm, "kind": "image", "group": "board", "label": LABEL[lm] + ": on the board", "file": p, "takes": [], "text": BOARD,
                        "meta": {"status": "candidate", "context": "A picture of the game, to judge the size and the ground. Nothing is installed from this row."}})
        pics = rel(*["pictures/%s_%s.webp" % (lm, r) for r in ROUNDS])
        if pics:
            out.append({"id": "from_" + lm, "kind": "image", "group": "made_from", "label": LABEL[lm] + ": what it was made from", "file": pics[0], "takes": takes(pics),
                        "text": CONCEPT[lm], "meta": {"status": "candidate", "context": "Only worth a look if no model take is right: a new model is made from the one you pick here."}})
    order = ["crown", "models", "board", "made_from"]
    return sorted(out, key=lambda i: order.index(i["group"]))


def cost():
    rows, spent = {}, 0.0
    with open(c.f.LEDGER) as fh:
        for line in fh:
            e = json.loads(line)
            spent = max(spent, float(e.get("spent_after") or 0))
            if e.get("credits_charged"):
                r = rows.setdefault(e["row"], [e["endpoint"], 0.0])
                r[1] += float(e["credits_charged"])
    total = sum(r[1] for r in rows.values())
    before = float(c.f.load_state().get("balance_before") or 0)
    out = ["# landmark_models_1231: Ludo credits", "",
           "%.1f credits for %d calls (cap 400): the Reliquary's three pictures, %d calls redrawing each landmark as one object (two takes each) and %d models. "
           "Balance before %.1f, after %.1f. Manifest: tools/ludo/batches/asc-3d-landmarks.json."
           % (total, len(rows), sum(1 for r in rows.values() if r[1] <= 1.0) - 3, sum(1 for r in rows.values() if r[1] > 1.0), before, before - spent),
           "", "| item | endpoint | credits |", "|---|---|---|"]
    out += ["| %s | %s | %.1f |" % (k, r[0], r[1]) for k, r in sorted(rows.items())]
    out += ["", "In the game as stand-ins, none of them a pick: a model for each landmark (assets/models/landmarks) and the Reliquary's picture take 2 "
            "(assets/ui/landmarks/reliquary.webp). Verdicts are the owner's."]
    with open(os.path.join(D, "COST.md"), "w") as fh:
        fh.write("\n".join(out) + "\n")
    return total


if __name__ == "__main__":
    shrink()
    rows = items()
    with open(os.path.join(D, "batch.json"), "w") as fh:
        json.dump({"batch": c.BATCH, "title": "Landmarks in 3D, and the Crown's own (12-31)", "items": rows}, fh, indent=1)
    print(len(rows), "rows;", cost(), "credits")
