#!/usr/bin/env python3
"""Joins harvest_shots.gd's pictures into captioned side-by-side JPEGs under 400 KB.   harvest_pairs.py SHOTS_DIR OUT_DIR"""
import json, os, sys, textwrap
from PIL import Image, ImageDraw, ImageFont
src, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
lines = json.load(open(src + "/lines.json"))
BOLD, PLAIN = [next(p for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % b, "/usr/share/fonts/truetype/liberation/LiberationSans-%s.ttf" % ("Bold" if b else "Regular")) if os.path.exists(p)) for b in ("-Bold", "")]
say = lambda k: " ".join(lines.get(k, []))
PAIRS = [
    ("1_today_vs_reaping", ("battle_today", "TODAY", say("battle_today")), ("battle_reaping", "THE REAPING", say("battle_reaping"))),
    ("2_today_vs_unburied", ("battle_today", "TODAY", say("battle_today")), ("battle_unburied", "THE UNBURIED", say("battle_unburied"))),
    ("3_today_vs_procession", ("recruit_today", "TODAY: Wickwardens are bought", ""), ("recruit_procession", "THE PROCESSION: they only rise", "")),
    ("4_procession_raise", ("battle_procession", "THE PROCESSION: the turn of the battle, nobody rises yet", say("battle_procession")), ("raise_procession", "The army stays one quiet turn", say("raise_procession"))),
    ("5_procession_burial", ("bury_before", "THE PROCESSION, as the Crown sees it", "A Crown army reaches the field."), ("bury_after", "It stands there a turn", say("bury_after"))),
]
W, H, CAP = 1000, 562, 92
for name, *sides in PAIRS:
    im = Image.new("RGB", (2 * W + 12, H + CAP), "#1C1B2A")
    d = ImageDraw.Draw(im)
    for i, (f, head, text) in enumerate(sides):
        x = i * (W + 12)
        im.paste(Image.open("%s/%s.png" % (src, f)).convert("RGB").resize((W, H), Image.LANCZOS), (x, CAP))
        d.text((x + 12, 8), head, font=ImageFont.truetype(BOLD, 22), fill="#E6B84E")
        d.text((x + 12, 38), "\n".join(textwrap.wrap(text, 92)[:2]), font=ImageFont.truetype(PLAIN, 18), fill="#F1ECE0")
    q = 88
    while True:
        im.save("%s/%s.jpg" % (out, name), quality=q)
        if os.path.getsize("%s/%s.jpg" % (out, name)) < 390_000 or q < 40:
            break
        q -= 6
    print(name, os.path.getsize("%s/%s.jpg" % (out, name)) // 1024, "KB")
