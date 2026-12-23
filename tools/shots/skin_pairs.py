#!/usr/bin/env python3
"""12-22 faction looks: joins skin_shots.gd's pictures into captioned before-and-after JPEGs.   skin_pairs.py SHOTS_DIR OUT_DIR [suffix]

One picture per faction and screen: today's interface on the left, the faction's look on the right, the same game at the same
moment. Each side is drawn at 1280 px wide (0.8 of the shot), so the textures stay legible; a third strip under them shows one
corner of both at full size."""
import os, sys
from PIL import Image, ImageDraw, ImageFont
src, out = sys.argv[1:3]
suffix = sys.argv[3] if len(sys.argv) > 3 else ""
os.makedirs(out, exist_ok=True)
BOLD = next(p for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf") if os.path.exists(p))
NAMES = {"kingdom": "the Aurel Crown", "beasts": "the Thornmane Clans", "candlewake": "the Candlewake", "setup": "each picker wears its faction's look"}
SCREENS = {"0_newgame": "the new game screen (no faction yet)", "1_map": "the map with a province card open", "2_chronicle": "the Chronicle", "3_report": "the turn report", "4_menu": "the game menu (a dialog)",
    "5_settings": "Settings (a dialog)"}
## the corner of the shot shown at full size under each pair (left, top, right, bottom), as fractions of the shot
DETAIL = {"0_newgame": (0.05, 0.3, 0.55, 0.72), "1_map": (0.0, 0.0, 0.5, 0.42), "2_chronicle": (0.5, 0.0, 1.0, 0.42), "3_report": (0.17, 0.07, 0.67, 0.49), "4_menu": (0.5, 0.05, 1.0, 0.47),
    "5_settings": (0.1, 0.05, 0.6, 0.47)}
W, CAP = 1280, 44
for faction, name in NAMES.items():
    for screen, what in SCREENS.items():
        files = ["%s/%s_%s_%s.png" % (src, faction, screen, state) for state in ("off", "on")]
        if not all(os.path.exists(f) for f in files):
            continue
        shots = [Image.open(f).convert("RGB") for f in files]
        H = round(W * shots[0].height / shots[0].width)
        box = DETAIL[screen]
        crops = [s.crop((int(box[0] * s.width), int(box[1] * s.height), int(box[2] * s.width), int(box[3] * s.height))) for s in shots]
        crops = [c.resize((W, round(W * c.height / c.width)), Image.LANCZOS) for c in crops]
        im = Image.new("RGB", (2 * W + 12, CAP + H + 8 + crops[0].height), "#1C1B2A")
        d = ImageDraw.Draw(im)
        heads = ["TODAY: %s" % what, "AS %s: the same screen" % name.upper()]
        for i in range(2):
            x = i * (W + 12)
            d.text((x + 12, 10), heads[i], font=ImageFont.truetype(BOLD, 22), fill="#E6B84E")
            im.paste(shots[i].resize((W, H), Image.LANCZOS), (x, CAP))
            im.paste(crops[i], (x, CAP + H + 8))
        path = "%s/%s_%s%s.jpg" % (out, faction, screen, suffix)
        q = 90
        while True:
            im.save(path, quality=q)
            if os.path.getsize(path) < 900_000 or q < 50:
                break
            q -= 5
        print(os.path.basename(path), os.path.getsize(path) // 1024, "KB")
