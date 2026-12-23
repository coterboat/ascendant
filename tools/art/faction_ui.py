#!/usr/bin/env python3
"""12-22 faction looks: build the interface textures in assets/ui/skin/<faction>/ from the raw art in assets/ui/skin/_src/.

    python3 tools/art/faction_ui.py [faction ...]

Per faction (docs/cloud-run-1222-factionui.md, ui/skin/skin_data.gd):
  panel.webp, raised.webp  the two faces, made seamless, in the face's ground colour, their detail held on the right side of the
                           face's worst pixel (never darker on a light face, never lighter on a dark one): the inks are measured
                           against that pixel.
  trim.png                 the frame at half the corner (120 px, 40 px corners)
  seal.png                 the emblem on the end-turn seal
  veil.png                 the Candlewake only: a black vignette stretched over big panels (darkens the edges, never lightens)
  frame.png                the nine-patch (144 px, 48 px corners, drawn at half size): two drawn rules and the corner ornament
  crest.png, knot.png      the ornaments, cut out, scaled, with a dark keyline so they read on any panel
Deterministic: the same raws give the same files. Needs Pillow and numpy.
"""
import colorsys
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "ui", "skin", "_src")
OUT = os.path.join(ROOT, "assets", "ui", "skin")
## Each face: the raw it is made from, its ground colour and its worst pixel (ui/skin/skin_data.gd holds the same two colours:
## no pixel of a light face is darker than `worst`, none of a dark face lighter). rule/rule2: the frame's drawn band.
LOOKS = {
    "kingdom": {
        "tile": {"src": "kingdom_vellum", "ground": "#E9DCBB", "worst": "#CDBD96", "light": True, "depth": 0.55},
        "raised": {"src": "kingdom_tile", "ground": "#12234F", "worst": "#152A63", "light": False, "depth": 0.50},
        "rule": (0xE9, 0xC4, 0x62), "rule2": (0x8A, 0x6A, 0x22)},
    "beasts": {
        "tile": {"src": "beasts_tile", "ground": "#2C1E12", "worst": "#3B2A1A", "light": False, "depth": 0.72},
        "raised": {"src": "beasts_bone", "ground": "#DCCDA9", "worst": "#BFAE87", "light": True, "depth": 0.6},
        "rule": (0xD9, 0xCB, 0xA8), "rule2": (0x6B, 0x2A, 0x20)},
    "candlewake": {
        "tile": {"src": "candlewake_iron", "ground": "#121116", "worst": "#26242C", "light": False, "depth": 0.85},
        "raised": {"src": "candlewake_tile", "ground": "#1F1D26", "worst": "#2F2C36", "light": False, "depth": 0.7},
        "rule": (0xB4, 0xA2, 0xEA), "rule2": (0x3A, 0x30, 0x5C), "halo": (0x6E, 0x5A, 0xB0)},
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float64)


def lin(c):
    c = np.asarray(c, dtype=np.float64) / 255.0
    return np.where(c <= 0.03928, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def luminance(rgb):
    l = lin(rgb)
    return 0.2126 * l[..., 0] + 0.7152 * l[..., 1] + 0.0722 * l[..., 2]


def find(name):
    for ext in (".png", ".webp", ".jpg"):
        p = os.path.join(SRC, name + ext)
        if os.path.exists(p):
            return p
    return None


def seamless(img):
    """Cross-fades the tile's edges into its wrapped self, so it repeats without a seam (a no-op on a tile that already does)."""
    a = np.asarray(img, dtype=np.float64)
    h, w = a.shape[:2]
    b = np.roll(np.roll(a, w // 2, axis=1), h // 2, axis=0)
    band = max(8, w // 10)
    x = np.minimum(np.arange(w), w - 1 - np.arange(w)).astype(np.float64)
    y = np.minimum(np.arange(h), h - 1 - np.arange(h)).astype(np.float64)
    m = np.clip(np.minimum(x[None, :], y[:, None]) / band, 0.0, 1.0)[..., None]
    return Image.fromarray(np.uint8(np.clip(a * m + b * (1.0 - m), 0, 255)))


def tile(faction, kind):
    """The raw as a face: its grey detail spread between the face's ground and its worst pixel (and a little past the ground the
    other way), in the ground's own hue. `depth` is how far toward black a dark face's detail runs (a light face's detail only
    runs from the worst pixel up)."""
    face = LOOKS[faction][kind]
    src = find(face["src"])
    if src is None:
        return
    img = seamless(Image.open(src).convert("RGB").resize((1024, 1024), Image.LANCZOS))
    grey = np.asarray(img, dtype=np.float64).mean(axis=2)
    lo, hi = np.percentile(grey, 0.5), np.percentile(grey, 99.5)
    t = np.clip((grey - lo) / max(1.0, hi - lo), 0.0, 1.0)
    ground, worst = rgb(face["ground"]), rgb(face["worst"])
    lg, lw = float(luminance(ground)), float(luminance(worst))
    if face["light"]:
        top = min(0.92, lg * 1.12)
        lum = lw + (top - lw) * t  # never darker than the worst pixel
    else:
        lum = lw * ((1.0 - face["depth"]) + face["depth"] * t)  # never lighter than the worst pixel
    base = lin(ground)
    k = (lum / lg)[..., None]
    linear = np.clip(base[None, None, :] * k, 0.0, 1.0)
    srgb = np.where(linear <= 0.0031308, linear * 12.92, 1.055 * linear ** (1 / 2.4) - 0.055) * 255.0
    out = np.ceil(srgb) if face["light"] else np.floor(srgb)  # rounding may never step past the bound
    # the hue shift of scaling a tinted colour can still cross the bound by a hair: clamp on luminance, exactly
    l = luminance(out)
    bad = (l < lw) if face["light"] else (l > lw)
    out[bad] = worst
    name = "panel.webp" if kind == "tile" else "raised.webp"
    Image.fromarray(np.uint8(np.clip(out, 0, 255))).save(os.path.join(OUT, faction, name), lossless=True, quality=80, method=6)


def cutout(name, size, keyline=3, halo_rgb=(0x12, 0x10, 0x16)):
    """A cut-out ornament scaled to fit `size`, on a transparent square, with a dark keyline behind it."""
    src = find(name)
    if src is None:
        return None
    img = Image.open(src).convert("RGBA")
    box = img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    if box:
        img = img.crop(box)
    img.thumbnail((size - 2 * keyline, size - 2 * keyline), Image.LANCZOS)
    canvas = Image.new("RGBA", (img.width + 2 * keyline, img.height + 2 * keyline), (0, 0, 0, 0))
    alpha = Image.new("L", canvas.size, 0)
    alpha.paste(img.getchannel("A"), (keyline, keyline))
    halo = alpha.filter(ImageFilter.MaxFilter(2 * keyline + 1)).filter(ImageFilter.GaussianBlur(0.8))
    canvas.paste(Image.new("RGBA", canvas.size, tuple(halo_rgb) + (255,)), (0, 0), halo)
    canvas.alpha_composite(img, (keyline, keyline))
    return canvas


def frame(faction, n=180, m=60, name="frame.png"):
    """The nine-patch: an outer and an inner rule, and the corner ornament in each corner (drawn for the top left, turned for the rest).
    The trim is the same at half the corner, for the top bar's plaques and the end-turn seal."""
    look = LOOKS[faction]
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    hi = tuple(min(255, int(c * 1.18) + 12) for c in look["rule"])
    d.rounded_rectangle((0, 0, n - 1, n - 1), radius=16, outline=(0x12, 0x10, 0x16, 255), width=12)  # the keyline the band sits in
    d.rounded_rectangle((2, 2, n - 3, n - 3), radius=14, outline=look["rule2"] + (255,), width=8)  # the band's shaded side
    d.rounded_rectangle((2, 2, n - 3, n - 3), radius=14, outline=look["rule"] + (255,), width=5)
    d.rounded_rectangle((3, 3, n - 4, n - 4), radius=13, outline=hi + (255,), width=2)  # its lit edge
    if m >= 60:
        d.rounded_rectangle((16, 16, n - 17, n - 17), radius=6, outline=look["rule"] + (110,), width=2)  # the inner hairline
    corner = cutout(faction + "_corner", m, keyline=2)
    if corner is not None:
        for i, at in enumerate([(0, 0), (n, 0), (n, n), (0, n)]):
            c = corner.rotate(-90 * i, expand=True)
            x = at[0] - (c.width if at[0] else 0)
            y = at[1] - (c.height if at[1] else 0)
            img.alpha_composite(c, (max(0, x), max(0, y)))
    img.save(os.path.join(OUT, faction, name))


def edge(faction):
    """The raised faces' nine-patch (48 px, 16 px corners, drawn at half size): what a button or a card is edged with."""
    look = LOOKS[faction]
    n = 48
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if faction == "kingdom":  # a gilt line inside the border, a stud in each corner (and the same in burnt gold for a vellum plaque)
        for name, col, a in (("edge_light.png", (0x8A, 0x5A, 0x10), 200), ("", look["rule"], 150)):
            img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
            d = ImageDraw.Draw(img)
            d.rounded_rectangle((5, 5, n - 6, n - 6), radius=6, outline=col + (a,), width=2)
            for x, y in ((6, 6), (n - 7, 6), (6, n - 7), (n - 7, n - 7)):
                d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=col + (235,))
            if name:
                img.save(os.path.join(OUT, faction, name))
    elif faction == "beasts":  # the bone plaque: a carved groove inside its rim, sinew stitches, a dab of war paint in two corners
        carve = (0x5E, 0x45, 0x2A)
        d.rounded_rectangle((4, 4, n - 5, n - 5), radius=6, outline=carve + (150,), width=1)
        d.rounded_rectangle((5, 5, n - 6, n - 6), radius=5, outline=(0xF4, 0xEB, 0xD2, 120), width=1)
        for k in range(3):
            a = 16 + k * 6 - 1
            for box in ((a, 8, a + 2, 9), (a, n - 10, a + 2, n - 9)):
                d.rectangle(box, fill=carve + (170,))
        d.line((6, 13, 13, 6), fill=(0xA0, 0x2A, 0x1C, 230), width=3)
        d.line((n - 7, n - 14, n - 14, n - 7), fill=(0xA0, 0x2A, 0x1C, 230), width=3)
    else:  # tallow running down from the top edge, in runs of uneven length; soot gathering along the bottom
        n = 112  # wider than it is tall: the 80 px between the corners repeat, so the runs don't read as a comb
        img = Image.new("RGBA", (n, 48), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        wax = (0xCF, 0xC6, 0xB4)
        d.rounded_rectangle((5, 2, n - 6, 5), radius=2, fill=wax + (150,))  # the pooled edge
        for x, h, a, w in ((13, 8, 165, 3), (36, 10, 175, 3), (55, 5, 140, 2), (79, 9, 170, 3), (98, 6, 150, 2)):  # five fat runs, none past 5 logical px
            d.rounded_rectangle((x - w, 3, x + w, 3 + h), radius=w, fill=wax + (a,))
            d.ellipse((x - w - 1, 3 + h - 3, x + w + 1, 3 + h + 2), fill=wax + (a,))
        d.rectangle((4, 42, n - 5, 44), fill=(0, 0, 0, 90))
    img.save(os.path.join(OUT, faction, "edge.png"))


def veil(faction):
    """The Candlewake's panels are candle-lit: clear in the middle, soot-dark toward every edge (a black nine-patch, 96 px corners)."""
    n, m = 256, 96
    y, x = np.mgrid[0:n, 0:n].astype(np.float64)
    d = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y)) / m  # 0 at the edge, 1 where the corners end
    a = np.clip(1.0 - d, 0.0, 1.0) ** 1.6 * 150.0
    img = np.zeros((n, n, 4), dtype=np.uint8)
    img[..., 3] = np.uint8(a)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, faction, "veil.png"))


def build(faction):
    os.makedirs(os.path.join(OUT, faction), exist_ok=True)
    tile(faction, "tile")
    tile(faction, "raised")
    frame(faction)
    frame(faction, 120, 40, "trim.png")
    edge(faction)
    if faction == "candlewake":
        veil(faction)
    for name, size in (("crest", 100), ("knot", 36), ("seal", 132)):
        # the seal's emblem stands over the map: a look may give it a halo of its own (the Candlewake's lantern is black on the sea)
        img = cutout("%s_%s" % (faction, name), size, 4 if name == "seal" else 3, LOOKS[faction].get("halo", (0x12, 0x10, 0x16)) if name == "seal" else (0x12, 0x10, 0x16))
        if img is not None:
            img.save(os.path.join(OUT, faction, name + ".png"))
    print("built", faction)


if __name__ == "__main__":
    for f in (sys.argv[1:] or sorted(LOOKS)):
        build(f)
