#!/usr/bin/env python3
"""12-22 faction looks: build the interface textures in assets/ui/skin/<faction>/ from the raw art in assets/ui/skin/_src/.

    python3 tools/art/faction_ui.py [faction ...]

Per faction (docs/cloud-run-1222-factionui.md, ui/skin/skin_data.gd):
  panel.webp, raised.webp  the tile, made seamless, its detail stretched and its brightness capped so that no pixel is lighter
                           than today's flat panel (#1C1B2A) or raised panel (#282740): text contrast can only go up.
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
PANEL_BG = (0x1C, 0x1B, 0x2A)
PANEL_RAISED = (0x28, 0x27, 0x40)

## hue/sat: the tile's tint (the art's own hue is kept where `keep` is 1). rule: the frame's two drawn lines.
LOOKS = {
    "kingdom": {"hue": 0.625, "sat": 0.62, "keep": 0.0, "rule": (0xE9, 0xC4, 0x62), "rule2": (0x8A, 0x6A, 0x22), "floor": 0.24},
    "beasts": {"hue": 0.075, "sat": 0.50, "keep": 0.0, "rule": (0xD9, 0xCB, 0xA8), "rule2": (0x6B, 0x2A, 0x20), "floor": 0.22},
    "candlewake": {"hue": 0.74, "sat": 0.16, "keep": 0.0, "rule": (0x8E, 0x86, 0x9C), "rule2": (0x2A, 0x26, 0x30), "floor": 0.08},
}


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


def tile(faction, cap_rgb, out_name, floor):
    """The raw tile as a dark face: its grey detail stretched between `floor` x cap and the cap, in the look's hue."""
    look = LOOKS[faction]
    src = find(faction + "_tile")
    if src is None:
        return
    img = seamless(Image.open(src).convert("RGB").resize((1024, 1024), Image.LANCZOS))
    a = np.asarray(img, dtype=np.float64)
    grey = a.mean(axis=2)
    lo, hi = np.percentile(grey, 1.0), np.percentile(grey, 99.7)
    t = np.clip((grey - lo) / max(1.0, hi - lo), 0.0, 1.0)
    cap = float(luminance(np.array(cap_rgb)))
    lum = cap * (floor + (1.0 - floor) * t)  # the target luminance of every pixel, never above the cap
    r, g, b = colorsys.hsv_to_rgb(look["hue"], look["sat"], 1.0)
    base = np.array([r, g, b])
    k = (lum / float(0.2126 * lin(base * 255)[0] + 0.7152 * lin(base * 255)[1] + 0.0722 * lin(base * 255)[2]))[..., None]
    linear = np.clip(lin(base * 255)[None, None, :] * k, 0.0, 1.0)
    srgb = np.where(linear <= 0.0031308, linear * 12.92, 1.055 * linear ** (1 / 2.4) - 0.055)
    out = np.floor(srgb * 255.0)  # floor: rounding up could step over the cap
    Image.fromarray(np.uint8(out)).save(os.path.join(OUT, faction, out_name), lossless=True, quality=80, method=6)


def cutout(name, size, keyline=3):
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
    canvas.paste(Image.new("RGBA", canvas.size, (0x12, 0x10, 0x16, 255)), (0, 0), halo)
    canvas.alpha_composite(img, (keyline, keyline))
    return canvas


def frame(faction):
    """The nine-patch: an outer and an inner rule, and the corner ornament in each corner (drawn for the top left, turned for the rest)."""
    look = LOOKS[faction]
    n, m = 240, 80
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    hi = tuple(min(255, int(c * 1.18) + 12) for c in look["rule"])
    d.rounded_rectangle((0, 0, n - 1, n - 1), radius=16, outline=(0x12, 0x10, 0x16, 255), width=12)  # the keyline the band sits in
    d.rounded_rectangle((2, 2, n - 3, n - 3), radius=14, outline=look["rule2"] + (255,), width=8)  # the band's shaded side
    d.rounded_rectangle((2, 2, n - 3, n - 3), radius=14, outline=look["rule"] + (255,), width=5)
    d.rounded_rectangle((3, 3, n - 4, n - 4), radius=13, outline=hi + (255,), width=2)  # its lit edge
    d.rounded_rectangle((18, 18, n - 19, n - 19), radius=6, outline=look["rule"] + (110,), width=2)  # the inner hairline
    corner = cutout(faction + "_corner", m, keyline=2)
    if corner is not None:
        for i, at in enumerate([(0, 0), (n, 0), (n, n), (0, n)]):
            c = corner.rotate(-90 * i, expand=True)
            x = at[0] - (c.width if at[0] else 0)
            y = at[1] - (c.height if at[1] else 0)
            img.alpha_composite(c, (max(0, x), max(0, y)))
    img.save(os.path.join(OUT, faction, "frame.png"))


def edge(faction):
    """The raised faces' nine-patch (48 px, 16 px corners, drawn at half size): what a button or a card is edged with."""
    look = LOOKS[faction]
    n = 48
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if faction == "kingdom":  # a gilt hairline inside the border, a stud in each corner
        d.rounded_rectangle((5, 5, n - 6, n - 6), radius=6, outline=look["rule"] + (95,), width=1)
        for x, y in ((6, 6), (n - 7, 6), (6, n - 7), (n - 7, n - 7)):
            d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=look["rule"] + (190,))
    elif faction == "beasts":  # stitches of sinew along every side, a painted notch in two corners
        for k in range(3):
            a = 16 + k * 6 - 1
            for box in ((a, 5, a + 2, 6), (a, n - 7, a + 2, n - 6), (5, a, 6, a + 2), (n - 7, a, n - 6, a + 2)):
                d.rectangle(box, fill=look["rule"] + (130,))
        d.line((5, 11, 11, 5), fill=(0xA8, 0x32, 0x28, 200), width=2)
        d.line((n - 6, n - 12, n - 12, n - 6), fill=(0xA8, 0x32, 0x28, 200), width=2)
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
    tile(faction, PANEL_BG, "panel.webp", LOOKS[faction]["floor"])
    tile(faction, PANEL_RAISED, "raised.webp", LOOKS[faction]["floor"] + 0.12)
    frame(faction)
    edge(faction)
    if faction == "candlewake":
        veil(faction)
    for name, size in (("crest", 84), ("knot", 36)):
        img = cutout("%s_%s" % (faction, name), size)
        if img is not None:
            img.save(os.path.join(OUT, faction, name + ".png"))
    print("built", faction)


if __name__ == "__main__":
    for f in (sys.argv[1:] or sorted(LOOKS)):
        build(f)
