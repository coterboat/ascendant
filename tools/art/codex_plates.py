#!/usr/bin/env python3
"""Codex plates from the Crown's and the Clans' shipped concept art (assets/concept/units, assets/concept/fortresses): each picture
laid on the terrain plates' parchment at their size, named for the codex page it illustrates (Art.codex_plate finds it by name).

  python3 tools/art/codex_plates.py        (needs Pillow; run from the repo root, then `godot --import`)
"""
from PIL import Image, ImageDraw, ImageFilter

SIZE = 768
PLATES = {  # codex key -> pictures under assets/concept, left to right
    "trait_shield_wall": ["units/spearmen"],
    "trait_volley": ["units/crossbowmen"],
    "trait_charge": ["units/knights"],
    "trait_inspire": ["units/knight_captain"],
    "trait_berserk": ["units/tuskers"],
    "trait_skirmish": ["units/fangthrowers"],
    "trait_fury": ["units/war_bear"],
    "trait_pack_leader": ["units/warchief"],
    "capital": ["fortresses/crownkeep", "fortresses/fangridge"],
}

paper = Image.open("assets/concept/codex/terrain_forest.webp").convert("RGB").getpixel((8, SIZE // 2))
for key, names in PLATES.items():
    plate = Image.new("RGB", (SIZE * len(names) if len(names) == 1 else SIZE * 3 // 2, SIZE), paper)
    each = plate.width // len(names)
    for i, name in enumerate(names):
        art = Image.open("assets/concept/%s.webp" % name).convert("RGBA")
        art = art.crop(art.getbbox())
        s = min((each - 90) / art.width, (SIZE - 110) / art.height)
        art = art.resize((round(art.width * s), round(art.height * s)), Image.LANCZOS)
        x, y = i * each + (each - art.width) // 2, SIZE - 60 - art.height
        if name.startswith("units/"):  # a soft shadow under the feet, so a cut-out stands on the page
            shade = Image.new("L", plate.size, 0)
            ImageDraw.Draw(shade).ellipse((x + art.width * 0.05, SIZE - 85, x + art.width * 0.95, SIZE - 42), fill=70)
            plate.paste((90, 70, 60), (0, 0), shade.filter(ImageFilter.GaussianBlur(10)))
        plate.paste(art, (x, y), art)
    plate.save("assets/concept/codex/%s.webp" % key, quality=90)
