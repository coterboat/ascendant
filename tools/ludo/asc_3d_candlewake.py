#!/usr/bin/env python3
"""asc-3d-candlewake (12-30): standing 3D models of the Candlewake's own fighters and rulers, from the figures of review/cw_figures_1230. Take 1 of each,
as stand-ins: the owner asked for everything worked on to be in the next build "in some capacity" and has not judged the figures. The models are candidates in
review/cw_models_1230, and the game wears them until he has. The pipeline is asc_3d_factions.py's.

    python3 tools/ludo/asc_3d_candlewake.py manifest | cost | run models --only ready | install | account
"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import asc_3d_factions as f  # noqa: E402

BATCH = "cw_models_1230"
f.BATCH, f.RID, f.CAP = "asc-3d-candlewake", "asccw3", 70.0
f.MANIFEST = os.path.join(HERE, "batches", f.BATCH + ".json")
f.LEDGER = os.path.join(f.ROOT, "review", BATCH, "ledger.jsonl")
f.PIC_CAND = "review/%s/pictures" % BATCH
f.GLB_CAND = "review/%s/models" % BATCH
f.RULERS = {}
f.rows_round2 = lambda: []
_rows = f.rows
f.rows = lambda: [r for r in _rows() if r["group"] == "units" and r["stage"] == "models" and r["pose"] == "ready"]

## id: (class, body height in men, faces, texture, the share of the model's height that is the body: the rest is a raised weapon or antlers)
WHO = {
    "half_death": ("ruler", 1.4, 8000, 1024, 0.90), "mother_tallow": ("ruler", 1.3, 8000, 1024, 0.97), "lamplighter": ("commander", 1.25, 6000, 1024, 0.86),
    "wickwardens": ("infantry", 1.0, 5000, 512, 0.76), "gleaners": ("infantry", 0.98, 5000, 512, 0.80), "hundred_wick": ("infantry", 1.3, 8000, 512, 1.0),
    "amber_saints": ("infantry", 1.05, 5000, 512, 0.98), "pyre_walkers": ("infantry", 1.03, 5000, 512, 1.0), "snuffed": ("infantry", 1.0, 5000, 512, 1.0),
    "chandlers_apprentices": ("ranged", 0.92, 5000, 512, 1.0), "wax_hounds": ("beast", 0.62, 6000, 512, 1.0), "tallow_stag": ("beast", 1.0, 8000, 512, 0.74),
    "guttering_bear": ("beast", 0.95, 8000, 512, 1.0),
}
f.UNITS = {k: dict(faction="candlewake", cls=v[0], body=v[1], faces=v[2], tex=v[3], beast=v[0] == "beast", who=k, outfit="", base="",
                   march="", strike="", fallen="") for k, v in WHO.items()}


## where the wick that carries the army's flame stands on each model: (up, side, front) in shares of its height, front = the way it faces
WICK = {"wickwardens": (0.785, -0.01, -0.01), "gleaners": (0.795, 0.05, 0.06), "hundred_wick": (0.99, 0.04, -0.02), "amber_saints": (0.99, -0.11, -0.04),
        "pyre_walkers": (0.99, 0.08, 0.21), "wax_hounds": (0.99, -0.07, -0.35), "tallow_stag": (0.99, 0.32, 0.48), "guttering_bear": (0.99, 0.0, 0.09)}
MAN, BASE = 6.0, 0.36  ## a man's height, and the round base a figure stands on, in the board's units (world3d/models.gd)


def inputs():
    for k in WHO:
        to = os.path.join(f.ROOT, f.pick_path("candlewake", k + "_ready"))
        if not os.path.exists(to):
            shutil.copy(os.path.join(f.ROOT, "review", "cw_figures_1230", k + "_t1.webp"), to)


def install():
    table = os.path.join(f.ROOT, "world3d", "models.json")
    for k, v in WHO.items():
        if not os.path.exists(os.path.join(f.ROOT, f.GLB_CAND, k + "_ready.glb")):
            continue
        e = f.install("model_%s_ready" % k, frac=v[4], notes="standing model only, a stand-in until the owner has judged it (review/%s)" % BATCH)
        lines = open(table).read().split("\n")
        for i, line in enumerate(lines):
            if line.startswith('\t\t"%s":' % k):
                row = json.loads("{" + line.strip().rstrip(",") + "}")[k]
                row.update({"model": e["path"], "height": e["size"]["men"], "poses": {"ready": e["path"]}, "pose_size": {"ready": e["size"]}})
                if k in WICK:  # the board turns a model to face -Z
                    up, side, front = (round(x * e["size"]["men"] * MAN, 3) for x in WICK[k])
                    row["fx_anchor"] = [-side, round(up + BASE, 3), -front]
                lines[i] = '\t\t"%s": %s%s' % (k, json.dumps(row), "," if line.rstrip().endswith(",") else "")
        open(table, "w").write("\n".join(lines))


if __name__ == "__main__":
    os.makedirs(os.path.dirname(f.LEDGER), exist_ok=True)
    inputs()
    if sys.argv[1:2] == ["install"]:
        install()
    else:
        f.main(sys.argv[1:])
