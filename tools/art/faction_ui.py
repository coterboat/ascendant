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
        # its panels carry a warm glow (glow.png) on top of the texture, so the texture itself stops at #201E24 and the glow's
        # brightest point brings its worst pixel to #302927, the bound the inks are measured against
        "tile": {"src": "candlewake_smokedwax", "ground": "#121116", "worst": "#201E24", "light": False, "depth": 0.93},
        "raised": {"src": "candlewake_smokedwax", "ground": "#1F1D26", "worst": "#262329", "light": False, "depth": 0.8},
        "rule": (0x8C, 0x80, 0x74), "rule2": (0x24, 0x20, 0x1E), "halo": (0xB8, 0x7A, 0x2A)},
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
        for name, col, a in (("", look["rule"], 150),):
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
    else:  # a candle's warm light along the bottom of the face (the tallow itself hangs under the box: drip.png)
        d = ImageDraw.Draw(img)
        for i, a in enumerate((70, 50, 32, 16, 6)):
            d.line((5, n - 5 - i, n - 6, n - 5 - i), fill=(0xFF, 0xB0, 0x48, a), width=1)
    img.save(os.path.join(OUT, faction, "edge.png"))


def wax_strip(width, height):
    """The middle of the wax strip (its ends cut off, so it repeats along an edge), scaled to `width` x `height`."""
    src = find("candlewake_waxstrip")
    if src is None:
        return None
    img = Image.open(src).convert("RGBA")
    img = img.crop(img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
    img = img.crop((int(img.width * 0.10), 0, int(img.width * 0.90), img.height))
    return img.resize((width, height), Image.LANCZOS)


def cap(faction):
    """The Candlewake's tallow hangs under its boxes, outside them, so it never runs into a box's own words: cap.png under panels
    (18 px drawn), drip.png under buttons and cards (9 px drawn), each repeated along the bottom edge."""
    strip = wax_strip(420, 36)
    if strip is not None:
        strip.save(os.path.join(OUT, faction, "cap.png"))
        wax_strip(230, 18).save(os.path.join(OUT, faction, "drip.png"))  # the same, small, under buttons and cards


def glow(faction):
    """A candle's light from the top of the panel: warm, strongest under the top edge (7 in 100 at most), gone 100 px down."""
    n, m = 512, 200
    y = np.mgrid[0:n, 0:n][0].astype(np.float64)
    x = np.mgrid[0:n, 0:n][1].astype(np.float64)
    down = np.clip(1.0 - y / m, 0.0, 1.0) ** 1.4
    side = np.clip(np.minimum(x, n - 1 - x) / m, 0.0, 1.0) ** 0.7
    img = np.zeros((n, n, 4), dtype=np.uint8)
    img[..., 0], img[..., 1], img[..., 2] = 255, 180, 80
    img[..., 3] = np.uint8(down * side * 0.07 * 255.0)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, faction, "glow.png"))


def wax_kit(faction):
    """The melting look's wax, from the painted kit (assets/ui/skin/_src/candlewake_wax_*.png, cut out by Ludo): each piece trimmed
    to its own bounds and scaled to the size it is drawn from. SkinBox places and stretches them per box; a piece that is missing
    (rejected in review) falls back to the drawn shape."""
    # (source piece, built file, size, crop of the trimmed piece, share of its height over which its top fades in)
    for piece, name, size, crop, fade in (("wax_top_lip", "wax_lip.png", (512, 40), None, 0.0),
            # a spill over a panel's top corner: the long drip whole, its fat head on the lip, tapering to its bulb
            ("wax_long_drip", "wax_spill.png", (64, 320), None, 0.0),
            ("wax_foot_curtain", "wax_foot.png", (512, 200), (0.0, 0.42, 1.0, 1.0), 0.0),
            # a run from the foot: the drip without its head, its top fading in so no flat join shows where it leaves the curtain
            ("wax_long_drip", "wax_drip.png", (56, 256), (0.0, 0.33, 1.0, 1.0), 0.4),
            # a button's short sag: the curtain's low end, two runs wide, its cut end tapered up to nothing (see below)
            ("wax_foot_curtain", "wax_sag.png", (224, 120), (0.0, 0.42, 0.45, 1.0), -0.5),
            ("wax_pool", "wax_pool.png", (256, 80), None, 0.0)):
        src = find("%s_%s" % (faction, piece))
        if src is None:
            continue
        img = Image.open(src).convert("RGBA")
        img = img.crop(img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
        if crop:
            img = img.crop((int(crop[0] * img.width), int(crop[1] * img.height), int(crop[2] * img.width), int(crop[3] * img.height)))
        img = img.resize(size, Image.LANCZOS)
        if fade > 0.0:
            px = np.asarray(img).astype(np.float64)
            ramp = np.clip(np.arange(size[1]) / (fade * size[1]), 0.0, 1.0) ** 1.5
            px[..., 3] *= ramp[:, None]
            img = Image.fromarray(np.uint8(px), "RGBA")
        elif fade < 0.0:  # the right-hand share of the piece thins away: its lower edge curves up to meet the top at the end
            px = np.asarray(img).astype(np.float64)
            yy, xx = np.mgrid[0:size[1], 0:size[0]].astype(np.float64)
            t = np.clip((xx - size[0] * (1.0 + fade)) / (size[0] * -fade), 0.0, 1.0)
            px[..., 3] *= np.clip((size[1] * (1.0 - t ** 1.7) * 0.8 + size[1] * 0.2 * (1.0 - t) - yy) / 3.0, 0.0, 1.0)
            img = Image.fromarray(np.uint8(px), "RGBA")
        img.save(os.path.join(OUT, faction, name))


CURSORS = {  # fill at the tail, fill at the tip, outline, a line of light down the leading edge
    "kingdom": ((0xE9, 0xC7, 0x66), (0xFB, 0xEE, 0xC2), (0x14, 0x20, 0x4A), (0xFF, 0xFA, 0xE6)),      # gilt, navy edge
    "beasts": ((0xE6, 0xDC, 0xC0), (0xB5, 0x39, 0x1E), (0x24, 0x16, 0x0C), (0xF6, 0xF0, 0xDE)),       # a bone claw, its point blooded
    "candlewake": ((0xEB, 0xD9, 0xAE), (0xFF, 0xA8, 0x3C), (0x16, 0x0E, 0x08), (0xFF, 0xF6, 0xDC)),   # tallow, its point alight
}


def cursor(faction):
    """The pointer in a look: the ordinary arrow's shape and hot spot (its point, 2 px in from the corner), 32 px, in the look's
    material, with a dark outline and a light fill so it shows on any face and on the map. Drawn here, not generated."""
    tail, tip, line, light = CURSORS[faction]
    k, n = 8, 32
    pts = [(2, 2), (2, 24), (8, 18.5), (12, 27.5), (16.5, 25.5), (12.5, 17), (20.5, 17)]
    big = Image.new("RGBA", (n * k, n * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    P = [(x * k, y * k) for x, y in pts]
    d.polygon(P, fill=line + (255,))
    d.line(P + [P[0]], fill=line + (255,), width=int(2.6 * k), joint="curve")
    # the fill, shaded from the point to the tail
    fill = Image.new("RGBA", big.size, (0, 0, 0, 0))
    yy = np.mgrid[0:n * k, 0:n * k][0].astype(np.float64) / (n * k)
    t = np.clip((yy - 0.06) / 0.34, 0.0, 1.0)[..., None]
    rgb = np.array(tip)[None, None, :] * (1.0 - t) + np.array(tail)[None, None, :] * t
    mask = Image.new("L", big.size, 0)
    ImageDraw.Draw(mask).polygon(P, fill=255)
    arr = np.dstack([np.uint8(rgb), np.asarray(mask)])
    fill = Image.fromarray(arr, "RGBA")
    big.alpha_composite(fill)
    ImageDraw.Draw(big).line([(3.2 * k, 5 * k), (3.2 * k, 20 * k)], fill=light + (255,), width=int(0.8 * k))
    big.resize((n, n), Image.LANCZOS).save(os.path.join(OUT, faction, "cursor.png"))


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
        cap(faction)
        glow(faction)
        wax_kit(faction)
    cursor(faction)
    for name, size in (("crest", 100), ("knot", 36), ("seal", 132)):
        # the seal's emblem stands over the map: a look may give it a halo of its own (the Candlewake's lantern is black on the sea)
        img = cutout("%s_%s" % (faction, name), size, 4 if name == "seal" else 3, LOOKS[faction].get("halo", (0x12, 0x10, 0x16)) if name == "seal" else (0x12, 0x10, 0x16))
        if img is not None:
            img.save(os.path.join(OUT, faction, name + ".png"))
    print("built", faction)


if __name__ == "__main__":
    for f in (sys.argv[1:] or sorted(LOOKS)):
        build(f)
