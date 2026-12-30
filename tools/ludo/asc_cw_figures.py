#!/usr/bin/env python3
"""The Candlewake's whole host as figures for its 3D models (12-30, Alex: "see where we're at with the Candlewick models for the
in-game models", then yes to fresh figures here). Two takes a unit -> the Review Table batch review/cw_figures_1230.

    python3 tools/ludo/asc_cw_figures.py figures [ids]    python3 tools/ludo/asc_cw_figures.py batch

Each is an edit of art he already accepted: the figure cut from the canon sheet with the shipped portrait beside it. No model is made
from a figure he has not kept. A file on disk is never made twice. The wicks are unlit: the game puts its own flame on them.
"""
import base64
import concurrent.futures as cf
import io
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ludo  # noqa: E402
import asc_3d_factions as F  # noqa: E402
from asc_commanders import ROOT, _img, call  # noqa: E402

OUT = "review/cw_figures_1230"
TAKES = 2
SHEET = "candlewake_host_war.png"
HOLLOW = "a pitch-black hollow where the face would be with one small lilac light deep inside"
WICK = "the short black wick on top bare and unlit"

## src: (file in assets/_concept/lore/candlewake, crop box or None). face: the shipped portrait beside it, or None.
UNITS = {
    "half_death": dict(name="Half-Death", src=(SHEET, (0, 60, 300, 793)), face="rulers/half_death", who="the tall pale god in tattered ivory robes",
        look="the same long bald head, half smooth pale alabaster with a closed eye and half dark with a lilac edge, high soot-black collar, "
             "tattered ivory robes over black, lilac sash, brass belt, soot-black hands, a crooked dark staff with a small brass lantern",
        stance="standing tall and calm, the staff upright at arm's length with clear space between it and the body, the other hand open at his side"),
    "mother_tallow": dict(name="Mother Tallow", src=(SHEET, (290, 60, 420, 793)), face="rulers/mother_tallow", who="the living woman in the soot-black apron",
        look="the same warm brown skin, grey-streaked dark hair in a bun, white shirt with rolled sleeves, long soot-black apron over an ivory "
             "skirt stiff with wax at the hem, lilac ribbon, brass shears and a leather pouch at her belt, a white candle in her hand",
        stance="standing with her feet apart, the candle held out a little before her in one hand, the other arm away from her side"),
    "lamplighter": dict(name="the Lamplighter", src=(SHEET, (450, 60, 672, 793)), face="candlewake/lamplighter", who="the tall cloaked figure with the lantern pole",
        look="a pale wax hood around " + HOLLOW + ", " + WICK + ", a high-collared black cloak edged in lilac, a lilac bow at the throat, brass "
             "belts, a very tall brass pole with a lantern at its head",
        stance="standing stern with feet apart, the pole upright at arm's length, the lantern well above the head, the other arm a little away"),
    "wickwardens": dict(name="Wickwardens", src=(SHEET, (705, 60, 922, 793)), face="candlewake/wickwardens", who="the hooded wax soldier with spear and shield",
        look="a thick dripping ivory wax hood around " + HOLLOW + ", " + WICK + ", a tall dripping wax shield, a long spear with a steel head, soot-black "
             "wrappings, a brass-buckled belt, lilac cloth",
        stance="standing guard with feet apart, the spear upright at arm's length, the shield held a little out from the body"),
    "gleaners": dict(name="Gleaners", src=(SHEET, (915, 60, 1165, 793)), face="candlewake/gleaners", who="the lean stooped wax figure with the long crescent hook",
        look="a swept ragged ivory wax hood around " + HOLLOW + ", " + WICK + ", dripping wax over soot-black wrappings, a long pole with a great brass "
             "crescent hook",
        stance="crouched ready with feet apart, the hook held out with clear space between it and the body"),
    "hundred_wick": dict(name="the Hundred-Wick", src=(SHEET, (1170, 60, 1485, 793)), face="candlewake/hundred_wick", who="the hulking mound of many wax hoods",
        look="one fused mass of many hooded ivory wax shells over soot, a dozen dark hood openings each with a small lilac light inside, a crest of "
             "short bare unlit black wicks, two heavy legs and two massive dripping arms",
        stance="standing planted on two massive legs, both arms hanging a little away from the body"),
    "amber_saints": dict(name="Amber Saints", src=(SHEET, (1490, 60, 1700, 793)), face="candlewake/amber_saints", who="the heavy crowned wax champion with the spiked mace",
        look="wax the clear golden amber of the portrait everywhere, a crown-shaped amber wax helm around " + HOLLOW + ", " + WICK + ", heavy amber wax "
             "shoulders and forearms over soot-black, a brass-buckled belt, a big mace whose head is a lump of amber wax with brass spikes",
        stance="standing broad with feet apart, the mace held across him in both hands with clear space before his chest"),
    "pyre_walkers": dict(name="Pyre-Walkers", src=(SHEET, (1690, 60, 1983, 793)), face="candlewake/pyre_walkers", who="the lean running wax figure with two sickles",
        look="wax the deep blood red of the portrait everywhere, a red wax hood streaming backwards around " + HOLLOW + ", " + WICK + ", thin soot-black "
             "limbs with red wax drips, a brass-buckled belt, lilac rags, one curved brass sickle in each hand",
        stance="leaning forward ready to run, feet apart and both flat on the floor, a sickle held out to each side"),
    "snuffed": dict(name="the Snuffed", src=(SHEET, (705, 60, 922, 793)), face="candlewake/snuffed", who="the hooded wax soldier, now gone out",
        look="a cracked dripping ivory wax hood around an empty pitch-black hollow, dark inside, a short burnt black wick on top, unlit, "
             "dull greyish wax sagging over soot-black wrappings, both hands empty",
        stance="standing slumped and lost, head hanging, both empty arms loose and a little away from the body"),
    "chandlers_apprentices": dict(name="the Chandler's Apprentices", src=("chandlers_apprentices.webp", None), face="candlewake/chandlers_apprentices",
        who="the figure in the smooth white wax cowl with the candle",
        look="a smooth white wax cowl around an empty pitch-black hollow, a wax mantle dripping over a long soot-black robe, a brass-buckled leather "
             "belt, a thin white candle in one hand",
        stance="standing at ease with feet apart, the candle held up in one hand well clear of the body, the other arm a little away"),
    "wax_hounds": dict(name="Wax Hounds", src=("candlebeast_wax_hounds__codex.png", (380, 250, 1130, 900)), face="candlewake/wax_hounds", beast=True,
        who="the single wax hound in the middle", look="a lean soot-black hound under dripping ivory wax, dark hollow eyes with a small lilac light, a ragged "
             "wax muzzle, one short bare black wick on its shoulders, unlit", stance="standing alert, head low, all four legs apart"),
    "tallow_stag": dict(name="the Tallow Stag", src=("candlebeast_tallow_stag__codex.png", None), face=None, beast=True, who="the great wax stag",
        look="a soot-black stag under dripping ivory wax, dark hollow eyes with a small lilac light, huge branching wax antlers ending in short bare "
             "black wicks, unlit", stance="standing proud, head high, all four legs apart"),
    "guttering_bear": dict(name="the Guttering Bear", src=("candlebeast_guttering_bear__codex.png", None), face="candlewake/guttering_bear", beast=True,
        who="the great wax bear", look="a hulking soot-black bear under thick dripping ivory wax, dark hollow eyes with a small lilac light, one short bare "
             "black wick on its back, unlit", stance="standing heavy on all four legs, head low"),
}


def path(uid, k):
    return os.path.join(ROOT, OUT, "%s_t%d.webp" % (uid, k))


def figure(uid):
    from PIL import Image
    u = UNITS[uid]
    outs = [path(uid, k) for k in range(1, TAKES + 1)]
    if all(map(os.path.exists, outs)):
        return
    canvas = Image.new("RGB", (1024, 1024), (214, 214, 214))
    im = Image.open(os.path.join(ROOT, "assets/_concept/lore/candlewake", u["src"][0])).convert("RGBA")
    if u["src"][1]:
        im = im.crop(u["src"][1])
    wide = 1000 if not u["face"] else 640
    f = min(wide / im.width, 1000 / im.height)
    im = im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS)
    canvas.paste(im, ((wide + 12 - im.width) // 2, 1012 - im.height), im)
    beside = ""
    if u["face"]:
        face = Image.open(os.path.join(ROOT, "assets/portraits", u["face"] + ".webp")).convert("RGB")
        face = face.resize((345, 460), Image.LANCZOS)
        canvas.paste(face, (1024 - 345 - 8, 12))
        beside = " The small picture at the top right is the portrait of the same character: take the head and the colours from it."
    buf = io.BytesIO()
    canvas.save(buf, "PNG")
    prompt = ("%s Subject: only %s from the left of this picture, %s, %s. Same thick clean dark outline.%s Replace the whole "
              "canvas with this one full figure." % (F.C_MODEL_BEAST if u.get("beast") else F.C_MODEL, u["who"], u["look"], u["stance"], beside))
    F.check_prompt(prompt)
    got = call(OUT, uid + "_figure", "/assets/image/edit", {"image": "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode(),
        "prompt": prompt, "image_type": "asset", "n": TAKES, "augment_prompt": False})
    for p, data in zip(outs, got):
        pic = _img(data, grey=True)
        pic.thumbnail((1024, 1024))
        pic.save(p, quality=90)
    print(uid, len(got), flush=True)


def batch():
    items = []
    for uid, u in UNITS.items():
        have = [os.path.basename(path(uid, k)) for k in range(1, TAKES + 1) if os.path.exists(path(uid, k))]
        if have:
            items.append({"id": uid + "_ready", "kind": "image", "label": u["name"] + ": whole figure", "file": have[0], "group": "rulers" if "rulers/" in str(u["face"])
                else "candlebeasts" if u.get("beast") else "host", "text": u["look"], "takes": [{"file": f, "label": "take %d" % (i + 2)} for i, f in enumerate(have[1:])],
                "target": "assets/_concept/candlewake/%s_ready.webp" % uid, "meta": {"status": "candidate",
                "context": "What the 3D model and its poses are made from. The wicks are unlit on purpose: the game lights them. No model is made until this is accepted."}})
    with open(os.path.join(ROOT, OUT, "batch.json"), "w") as f:
        json.dump({"batch": os.path.basename(OUT), "title": "The Candlewake's host: figures for its models", "items": items}, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    if sys.argv[1:2] == ["figures"]:
        ludo.KEY = ludo.api_key()
        os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
        with cf.ThreadPoolExecutor(4) as ex:
            for uid, fut in [(x, ex.submit(figure, x)) for x in (sys.argv[2:] or UNITS)]:
                try:
                    fut.result()
                except Exception as e:  # one failed job must not lose the others
                    print("FAILED", uid, str(e)[:300], flush=True)
        print("done", flush=True)
    batch()
