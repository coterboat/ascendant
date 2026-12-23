#!/usr/bin/env python3
"""12-22 faction looks, round two: today / round one / round two of the same screen as one picture.

    skin_triptychs.py TODAY_AND_ROUND1_DIR ROUND2_DIR OUT_DIR [ALT_DIR]

The first directory holds skin_shots.gd's <faction>_<screen>_off.png (today) and _on.png (round one, shot before round two was
built); the second holds round two's _on.png. Per faction: three screens as triptychs with a full-size corner under each, one
picture of the end-turn seal in all three, and one of a tooltip (today's and round two's; round one had no tooltip shot).
ALT_DIR: the Crown the other way round (the blue-field trial), set beside the vellum Crown."""
import os, sys
from PIL import Image, ImageDraw, ImageFont
old, new, out = sys.argv[1:4]
alt = sys.argv[4] if len(sys.argv) > 4 else ""
os.makedirs(out, exist_ok=True)
BOLD = next(p for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf") if os.path.exists(p))
NAMES = {"kingdom": "THE AUREL CROWN", "beasts": "THE THORNMANE CLANS", "candlewake": "THE CANDLEWAKE"}
SCREENS = {"1_map": ("the map, a province card open", (0.0, 0.0, 0.42, 0.5)), "2_chronicle": ("the Chronicle", (0.58, 0.0, 1.0, 0.5)),
    "4_menu": ("the game menu", (0.58, 0.04, 1.0, 0.54)), "5_settings": ("Settings", (0.1, 0.08, 0.52, 0.58)), "3_report": ("the turn report", (0.17, 0.07, 0.59, 0.57))}
W, CAP = 1066, 44
## PREFIX and the middle and last headings can be set for a later round: PREFIX=r3_ MID="ROUND TWO" LAST="ROUND THREE"
PREFIX = os.environ.get("PREFIX", "r2_")
MID = os.environ.get("MID", "ROUND ONE")
LAST = os.environ.get("LAST", "ROUND TWO")


def save(im, name):
    path = os.path.join(out, name)
    q = 90
    while True:
        im.save(path, quality=q)
        if os.path.getsize(path) < 560_000 or q < 45:
            break
        q -= 5
    print(name, os.path.getsize(path) // 1024, "KB")


def strip(shots, heads, name, box=None, scale_to=W):
    """`shots` side by side under their headings; with `box`, that corner of each at full size underneath."""
    shots = [s.convert("RGB") for s in shots]
    H = round(scale_to * shots[0].height / shots[0].width)
    crops = []
    if box:
        crops = [s.crop((int(box[0] * s.width), int(box[1] * s.height), int(box[2] * s.width), int(box[3] * s.height))) for s in shots]
        crops = [c.resize((scale_to, round(scale_to * c.height / c.width)), Image.LANCZOS) for c in crops]
    n = len(shots)
    im = Image.new("RGB", (n * scale_to + (n - 1) * 10, CAP + H + (8 + crops[0].height if crops else 0)), "#1C1B2A")
    d = ImageDraw.Draw(im)
    for i in range(n):
        x = i * (scale_to + 10)
        d.text((x + 10, 10), heads[i], font=ImageFont.truetype(BOLD, 21), fill="#E6B84E")
        im.paste(shots[i].resize((scale_to, H), Image.LANCZOS), (x, CAP))
        if crops:
            im.paste(crops[i], (x, CAP + H + 8))
    save(im, name)


for f, name in NAMES.items():
    for screen, (what, box) in SCREENS.items():
        files = ["%s/%s_%s_off.png" % (old, f, screen), "%s/%s_%s_on.png" % (old, f, screen), "%s/%s_%s_on.png" % (new, f, screen)]
        if all(os.path.exists(p) for p in files):
            strip([Image.open(p) for p in files], ["TODAY: %s" % what, MID, "%s: %s" % (LAST, name)], "%s%s_%s.jpg" % (PREFIX, f, screen), box)
    # the end-turn seal, cut from the map shot at full size (it sits in the bottom right corner), three times life size
    files = ["%s/%s_1_map_off.png" % (old, f), "%s/%s_1_map_on.png" % (old, f), "%s/%s_1_map_on.png" % (new, f)]
    if all(os.path.exists(p) for p in files):
        seals = [Image.open(p).crop((1280, 760, 1600, 900)) for p in files]
        strip(seals, ["TODAY: End turn", MID, "%s: %s" % (LAST, name)], "%s%s_seal.jpg" % (PREFIX, f), None, 960)
    tips = [p for p in ("%s/%s_6_tooltip_off.png" % (new, f), "%s/%s_6_tooltip_on.png" % (new, f)) if os.path.exists(p)]
    if len(tips) == 2:
        strip([Image.open(p).crop((0, 60, 900, 900)) for p in tips], ["TODAY: a tooltip (Recruit)", "%s: %s" % (LAST, name)], "%s%s_tooltip.jpg" % (PREFIX, f), None, 1200)
# the battle report and the battle being watched: today's and each look's, the same battle of a saved game
for screen, what in (("7_battle_report", "the battle report"), ("8_battle_watch", "a battle being watched")):
    files = ["%s/kingdom_%s_off.png" % (new, screen)] + ["%s/%s_%s_on.png" % (new, f, screen) for f in NAMES]
    if all(os.path.exists(p) for p in files):
        strip([Image.open(p) for p in files], ["TODAY: %s" % what] + list(NAMES.values()), "%s%s.jpg" % (PREFIX, screen[2:]), None, 800)
if alt:
    for screen, (what, box) in SCREENS.items():
        files = ["%s/kingdom_%s_on.png" % (new, screen), "%s/kingdom_%s_on.png" % (alt, screen)]
        if all(os.path.exists(p) for p in files):
            strip([Image.open(p) for p in files], ["THE CROWN, vellum panels and blue plaques (built): %s" % what, "THE CROWN the other way round: a blue field, vellum plaques"],
                "r2_kingdom_both_%s.jpg" % screen, box, 1280)
