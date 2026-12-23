#!/usr/bin/env python3
"""The Crown under the two-track proposal (docs/design-notes/tech-trees-1222.md, "Two tracks?"): one SVG.
  python3 tools/design/two_tracks_1222.py OUT.svg     (tools/design/techtree_1222_png.js DIR makes the PNG)"""
import html
import sys

ROADS = [
    ("the Dawn Road", "#d9a520", ["Dawn Chapels|Sunlance, Adepts", "The Dawn Office|Dawn Blessing", "Hospitallers|heal on the march", "The Noon Choir|Sunburst, Mastery"],
     "3 battles won by an army with a caster", ["Oath of the Dawn|Tithe of Light", "Celestial Host|your people change", "The Dawn Unending|far end"]),
    ("the Forge Road", "#6f7f8f", ["Remount Stables|cheap Knights", "Wardens of Law|Shield of Law", "Siege Foundry|cheap rams", "The Iron Law|Bastion, Mastery"],
     "2 hills provinces held 3 turns", ["Oath of the Forge|Deep Mines", "Living Iron|your people change", "The Colossus Wakes|far end"]),
    ("the Road of Writs", "#3f7fbf", ["Market Charters|plains pay", "King's Highways|road moves", "Watch Rolls|tolls, Watch 3", "Lords Lieutenant|commanders"],
     "6 provinces held with no enemy next door", ["Oath of the Writ|the King's Peace", "The Great Charter|ruler power", "The King's Own|far end"]),
    ("the Road of Marches", "#a0522d", ["March Wardens|palisades for 10", "Sappers|sieges +1", "March Law|captured forts work", "The Ring of Keeps|forts a level up"],
     "3 forts you raised or took, each held 3 turns", ["Oath of the March|border pay", "The Marcher Lords|a keep's garrison", "The Royal Ordnance|far end"]),
]
W, H = 1600, 860
e = html.escape
s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="DejaVu Sans, sans-serif">',
     f'<rect width="{W}" height="{H}" fill="#f6f1e4"/>',
     '<text x="40" y="48" font-size="28" font-weight="bold" fill="#2b2118">Aurel Crown: two tracks (proposed)</text>',
     '<text x="40" y="74" font-size="15" fill="#5a4a3a">What you know is bought with research. Who you become is earned with Fealty: take land, hold it, fortify it.</text>']
# headers
s.append('<rect x="20" y="92" width="930" height="748" rx="12" fill="#3f6fbf" opacity="0.07"/>')
s.append('<text x="36" y="118" font-size="18" font-weight="bold" fill="#2b4f8f">THE RESEARCH TREE  ·  paid in research  ·  22 nodes, about half in a 40-turn game</text>')
s.append('<rect x="970" y="92" width="610" height="748" rx="12" fill="#b8860b" opacity="0.10"/>')
s.append('<text x="986" y="118" font-size="18" font-weight="bold" fill="#7a5a0b">THE OATH TRACK  ·  paid in Fealty  ·  walk one road of four</text>')


def card(x, y, w, h, fill, stroke, name, sub, bold=False):
    return [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="{fill}" stroke="{stroke}" stroke-width="{3 if bold else 1.6}"/>',
            f'<text x="{x + 9}" y="{y + 22}" font-size="13" font-weight="bold" fill="#2b2118">{e(name)}</text>',
            f'<text x="{x + 9}" y="{y + 40}" font-size="11" fill="#5a4a3a">{e(sub)}</text>']


s.append('<text x="36" y="150" font-size="14" font-weight="bold" fill="#2b2118">Common Lore</text><text x="36" y="168" font-size="11" fill="#5a4a3a">20 each</text>')
for i, (n, sub) in enumerate([("Field Surgeons", "mend on your own land"), ("Quartermasters", "more fighters free"), ("Captains' Commissions", "a third commander"), ("Drillyard", "Spearmen, Crossbowmen")]):
    s += card(170 + i * 192, 132, 180, 50, "#fffaf0", "#8a7a5a", n, sub)
heads = [("Opening", "20"), ("Work", "35"), ("Work", "35"), ("Master Work", "60 · opened by a deed")]
for i, (hname, price) in enumerate(heads):
    s.append(f'<text x="{170 + i * 192 + 90}" y="212" font-size="13" text-anchor="middle" fill="#5a4a3a">{hname} · {price}</text>')
for i, (hname, price) in enumerate([("the Oath", "10 Fealty"), ("the Becoming", "25 Fealty"), ("the Height", "40 Fealty")]):
    s.append(f'<text x="{990 + i * 196 + 90}" y="212" font-size="13" text-anchor="middle" fill="#7a5a0b">{hname} · {price}</text>')
for j, (name, colour, works, deed, oaths) in enumerate(ROADS):
    y = 228 + j * 142
    s.append(f'<rect x="28" y="{y - 6}" width="1544" height="128" rx="10" fill="{colour}" opacity="0.13"/>')
    s.append(f'<text x="36" y="{y + 24}" font-size="14" font-weight="bold" fill="#2b2118">{e(name)}</text>')
    for i, wk in enumerate(works):
        n, sub = wk.split("|")
        x = 170 + i * 192
        if i > 0:
            s.append(f'<line x1="{x - 12}" y1="{y + 30}" x2="{x}" y2="{y + 30}" stroke="{colour}" stroke-width="4"/>')
        s += card(x, y, 180, 60, "#fffaf0" if i < 3 else "#eef3ff", colour, n, sub, bold=i == 3)
    s.append(f'<text x="{170 + 3 * 192}" y="{y + 80}" font-size="10.5" fill="#2b4f8f">opens at: {e(deed)}</text>')
    s.append(f'<text x="{170 + 3 * 192}" y="{y + 95}" font-size="10.5" fill="#2b4f8f">one line on its card: "2 of 3"</text>')
    for i, oa in enumerate(oaths):
        n, sub = oa.split("|")
        x = 990 + i * 196
        if i > 0:
            s.append(f'<line x1="{x - 16}" y1="{y + 30}" x2="{x}" y2="{y + 30}" stroke="#b8860b" stroke-width="4"/>')
        s += card(x, y, 180, 60, "#fff3c9" if i == 0 else "#ffe9a8", "#b8860b", n, sub, bold=True)
    # ties: Oath needs the Opening and one Work; Height needs the Master Work
    s.append(f'<path d="M {170 + 192 + 180} {y + 52} C 760 {y + 118}, 900 {y + 118}, 990 {y + 52}" fill="none" stroke="#7a5a0b" stroke-width="1.6" stroke-dasharray="5 4"/>')
    s.append(f'<text x="560" y="{y + 114}" font-size="10.5" fill="#7a5a0b">the Oath needs the Opening and one Work</text>')
    s.append(f'<path d="M {170 + 3 * 192 + 180} {y + 12} C 960 {y - 14}, 1300 {y - 14}, {990 + 2 * 196 + 20} {y}" fill="none" stroke="#2b4f8f" stroke-width="1.6" stroke-dasharray="5 4"/>')
s.append('<text x="990" y="812" font-size="12.5" fill="#7a5a0b">One Oath only. Swearing it closes the other three roads of this track,</text>')
s.append('<text x="990" y="830" font-size="12.5" fill="#7a5a0b">the other roads\' Master Works and the other school\'s greater working.</text>')
s.append('<text x="36" y="812" font-size="12.5" fill="#2b4f8f">The Height needs its road\'s Master Work (the blue line). Fealty: 2 for a captured province held 3 turns, 3 for a fort raised,</text>')
s.append('<text x="36" y="830" font-size="12.5" fill="#2b4f8f">2 for a battle won on your own land, 1 a turn for a landmark held, and 1 every second turn while you hold your capital.</text>')
s.append("</svg>")
open(sys.argv[1], "w").write("\n".join(s))
