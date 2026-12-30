#!/usr/bin/env python3
"""Writes review/commander_models_1230/batch.json from what asc_3d_commanders.py made: a model a row, and each pose's two pictures as takes."""
import json
import os

import asc_3d_commanders as c

D = os.path.join(c.f.ROOT, "review", c.BATCH)
LABEL = {"briar_seer": "Briar Seer", "packmother": "Packmother", "banneret": "Banneret", "lord_marshal": "Lord Marshal",
         "sunstone_magister": "Sunstone Magister", "pallbearer": "Pallbearer", "vigil_keeper": "Vigil Keeper",
         "vigil_keeper_b": "Vigil Keeper, second figure"}
# What to look for in a pair of pictures (seen by the one who made them; the pick is Alex's).
SEEN = {"packmother_march": "Take 1 grew the cleaver's blade on both sides of the shoulder; take 2 has an extra bone behind the head and a smaller blade.",
        "packmother_strike": "Take 1 holds a second, metal blade she never had. Take 2 is the clean one.",
        "banneret_march": "Take 1 walks but has lost the shield. Take 2 keeps it and nearly stands still.",
        "banneret_strike": "Take 1 puts the banner in the wrong direction for a thrust to the left; take 2 leads with it.",
        "lord_marshal_strike": "Take 1 points the baton at the enemy; take 2 holds it to his chest.",
        "sunstone_magister_fallen": "Take 2 still looks as if he were standing, tilted.",
        "lord_marshal_fallen": "Take 2 is propped up rather than lying."}
items = []
for uid, u in c.f.UNITS.items():
    for pose in c.f.POSES:
        glb = "models/%s_%s.glb" % (uid, pose)
        if os.path.exists(os.path.join(D, glb)):
            items.append({"id": "model_%s_%s" % (uid, pose), "kind": "model", "group": uid, "label": "%s: model, %s" % (LABEL[uid], pose), "file": glb, "takes": [],
                          "text": "Made from the figure you picked." if pose == "ready" else "Made from the picked %s picture." % pose,
                          "target": "assets/models/units/%s/%s_%s.glb" % (u["faction"], uid, pose), "meta": {"status": "candidate"}})
        a, b = ("pictures/%s_%s_c%d.webp" % (uid, pose, k) for k in (1, 2))
        if os.path.exists(os.path.join(D, a)):
            items.append({"id": "pic_%s_%s" % (uid, pose), "kind": "image", "group": uid, "label": "%s: %s pose" % (LABEL[uid], pose), "file": a,
                          "takes": [{"file": b, "label": "take 2"}] if os.path.exists(os.path.join(D, b)) else [], "text": (SEEN[uid + "_" + pose] + " Asked for: " if uid + "_" + pose in SEEN else "") + u[pose],
                          "meta": {"context": "The model of this pose is made from the one you pick.", "status": "candidate"}})
json.dump({"batch": c.BATCH, "title": "The hired commanders in 3D", "items": items}, open(os.path.join(D, "batch.json"), "w"), indent=1)
print(len(items), "rows")
