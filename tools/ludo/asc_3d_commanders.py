#!/usr/bin/env python3
"""asc-3d-commanders (12-30): 3D models of the hired commanders whose figures the owner picked (review/commanders_1230). The pipeline is
asc_3d_factions.py's; this holds who they are and their poses, and keeps everything in review/commander_models_1230 until he accepts it.

    python3 tools/ludo/asc_3d_commanders.py manifest | cost | run models --only ready | run poses | pick pic_<id>_<pose> <k> | run models | account
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import asc_3d_factions as f  # noqa: E402

BATCH = "commander_models_1230"
f.BATCH, f.RID, f.CAP = "asc-3d-commanders", "asccmd", 170.0
f.MANIFEST = os.path.join(HERE, "batches", f.BATCH + ".json")
f.LEDGER = os.path.join(f.ROOT, "review", BATCH, "ledger.jsonl")
f.PIC_CAND = "review/%s/pictures" % BATCH
f.GLB_CAND = "review/%s/models" % BATCH
f.RULERS = {}
f.rows_round2 = lambda: []
_rows = f.rows
f.rows = lambda: [r for r in _rows() if r["group"] == "units" and r["stage"] != "bases"]  # the owner picked the bases


def who(faction, body, name, march, strike, fallen):
    return dict(faction=faction, cls="commander", body=body, faces=6000, tex=1024, beast=False, who=name, outfit="", base="",
                march=march, strike=strike, fallen=fallen)


LIES = "fallen in battle, lying flat on his back on the floor with his arms out to the sides, %s, eyes closed"
f.UNITS = {
    "briar_seer": who("beasts", 1.1, "Thornmane briar seer",
                      "walking forward with his left leg ahead, leaning on the briar staff in his right hand, his left hand held out open before him",
                      "raising the briar staff high in both hands and calling a curse down, leaning forward, his mouth open in a chant",
                      LIES % "the briar staff lying on the floor beside him"),
    "packmother": who("beasts", 1.35, "Thornmane packmother",
                      "striding forward with her left leg ahead, the great bone cleaver resting on her right shoulder, her left arm raised forward as if calling her pack on",
                      "swinging the great bone cleaver in a wide slash across her body, lunging forward on her bent left leg, her jaws open in a snarl",
                      "fallen in battle, lying flat on her back on the floor with her arms out to the sides, the bone cleaver lying on the floor beside her, eyes closed"),
    "banneret": who("kingdom", 1.0, "Aurel Crown banneret",
                    "marching forward with his left leg ahead, the banner pole held upright before him in both hands, eyes ahead",
                    "lunging forward on his bent left leg, thrusting the banner pole ahead like a lance in his right hand, the shield raised on his left arm, a shout",
                    LIES % "the banner and the shield lying on the floor beside him"),
    "lord_marshal": who("kingdom", 1.15, "Aurel Crown lord marshal",
                        "striding forward with his left leg ahead, pointing the way with the brass baton in his outstretched right hand, the rolled map under his left arm",
                        "sweeping the brass baton down before him to order the attack, leaning forward on his bent left leg, shouting a command",
                        LIES % "his coat spread under him, the baton and the rolled map lying on the floor beside him"),
    "sunstone_magister": who("kingdom", 1.05, "Aurel Crown sunstone magister",
                             "walking forward with his left leg ahead, the sunstone staff upright in his right hand, his robe swinging",
                             "thrusting the sunstone staff forward in both hands to cast a spell, leaning forward on his bent left leg, a stern shout",
                             LIES % "the sunstone staff lying on the floor beside him"),
    "pallbearer": who("candlewake", 1.15, "Candlewake pallbearer",
                      "trudging forward with his left leg ahead, bent under the coffin on his back, the brass-headed club low in his right hand",
                      "swinging the brass-headed club down in an overhead blow, leaning forward, the coffin still on his back",
                      "fallen in battle, lying on his side on the floor, the coffin fallen open-side down behind him, the club lying on the floor beside him, his candle out"),
    "vigil_keeper": who("candlewake", 1.05, "Candlewake vigil keeper",
                        "walking forward in procession with his left leg ahead, the great candle held upright before him in both hands",
                        "raising the great candle high in his right hand to cast a spell, his left hand thrust forward with the fingers spread, his robe flaring",
                        "fallen in battle, lying flat on his back on the floor with his arms out to the sides, the great candle lying on the floor beside him, its flame out"),
}

f.UNITS["vigil_keeper_b"] = dict(f.UNITS["vigil_keeper"])  # he kept both figures: the second one, a variation

if __name__ == "__main__":
    os.makedirs(os.path.join(f.ROOT, "review", BATCH), exist_ok=True)
    f.main(sys.argv[1:])
