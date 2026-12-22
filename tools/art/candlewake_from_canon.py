#!/usr/bin/env python3
"""Builds the review batch review/cw_from_canon: Candlewake portraits and codex plates cut from concept art the owner already marked
Good (assets/_concept/lore/candlewake/CANON.md). No generator, no new picture: crops, a plain backdrop, a resize. Nothing is installed:
a Good on concept art is no verdict on in-game art, and the Candlewake's waits on the owner (ASC-CW-BASE).

  python3 tools/art/candlewake_from_canon.py        (needs Pillow; run from the repo root)
"""
import json
import os

from PIL import Image

LORE = "assets/_concept/lore/candlewake/"
OUT = "review/cw_from_canon/"
BACKDROP = (38, 35, 62, 255)  # the shipped portraits' indigo
# candlewake_host_war.png: figure -> (centre x, eye line y, crop width, x limits that keep the neighbours out)
HOST = {
    "rulers/half_death": (186, 190, 210, (0, 310)),
    "rulers/mother_tallow": (352, 306, 156, (278, 440)),
    "candlewake/lamplighter": (555, 262, 210, (437, 674)),
    "candlewake/wickwardens": (788, 326, 200, (672, 926)),
    "candlewake/gleaners": (1052, 380, 196, (930, 1150)),
    "candlewake/hundred_wick": (1312, 270, 320, (1146, 1478)),
}
PLATES = {  # codex key -> canon picture
    "long_vigil": "candlewake_capital__art_r3b.png",
    "fighting_the_candlewake": "candlewake_tide.png",
    "the_wake": "candlewake_melt.png",
    "path_candlewake": "candlewake_lineup.png",
    "wick": "candlewake_wickwardens.png",
}


NAMES = {"half_death": "Half-Death (ruler)", "mother_tallow": "Mother Tallow (ruler)", "lamplighter": "Lamplighter (commander)",
    "wickwardens": "Wickwardens", "gleaners": "Gleaners", "hundred_wick": "Hundred-Wick"}


def item(id, label, file, group, target, source):
    return {"id": id, "kind": "image", "label": label, "file": file, "group": group, "text": "", "takes": [], "target": target,
        "meta": {"context": "Cut from %s, which is canon (Good). In game now: no picture (a letter card, or a page without a plate). "
            "Accepting installs it; the Candlewake base (ASC-CW-BASE) is still unjudged, so nothing was installed." % source,
            "made_with": "tools/art/candlewake_from_canon.py", "status": "candidate"}}


def main():
    os.makedirs(OUT + "portraits", exist_ok=True)
    os.makedirs(OUT + "codex", exist_ok=True)
    items = []
    sheet = Image.open(LORE + "candlewake_host_war.png").convert("RGBA")
    for name, (cx, eye, w, (lo, hi)) in HOST.items():
        h = w * 4 // 3
        x, y = cx - w // 2, eye - int(h * 0.38)
        only = Image.new("RGBA", sheet.size)
        only.paste(sheet.crop((lo, 0, hi, sheet.height)), (lo, 0))
        cut = Image.new("RGBA", (w, h), BACKDROP)
        cut.alpha_composite(only.crop((x, y, x + w, y + h)))
        id = name.split("/")[1]
        cut.convert("RGB").resize((384, 512), Image.LANCZOS).save(OUT + "portraits/%s.webp" % id, quality=92)
        items.append(item(id, NAMES[id] + " portrait", "portraits/%s.webp" % id, "portraits", "assets/portraits/%s.webp" % name, "candlewake_host_war.png"))
    for key, source in PLATES.items():
        im = Image.open(LORE + source).convert("RGB")
        im.thumbnail((1024, 1024), Image.LANCZOS)
        im.save(OUT + "codex/%s.webp" % key, quality=90)
        items.append(item("codex_" + key, "Codex page picture: " + key, "codex/%s.webp" % key, "codex", "assets/concept/codex/%s.webp" % key, source))
    with open(OUT + "batch.json", "w") as f:
        json.dump({"batch": "cw_from_canon", "title": "Candlewake portraits and codex pictures cut from your own Good concept art",
            "items": items}, f, indent=1)
        f.write("\n")


main()
