#!/usr/bin/env python3
"""The harvest designs' table as one picture: harvest_chart.py OUT.jpg "Name=BENCH_DIR[+BENCH_DIR]" ...   (bench.sh 3w pairs; duels from the first)"""
import glob, json, os, re, subprocess, sys, tempfile
out, cols = os.path.abspath(sys.argv[1]), []
for a in sys.argv[2:]:
    name, dirs = a.split("=")
    dirs = dirs.split("+")
    d = dirs[0]
    rs = [json.loads(l) for e in dirs for f in sorted(glob.glob(e + "/3w_*.jsonl")) for l in open(f) if l.strip()]
    gained = sum(sum(r["force"].values()) for r in rs)
    duel = [re.search(who + r" (\d+)%", l) for who, key in (("Aurel Crown", "**Aurel Crown - Candlewake"), ("Thornmane Clans", "**Thornmane Clans - Candlewake"))
            for l in (open(d + "/pairs.md").read().split("\n") if os.path.exists(d + "/pairs.md") else []) if key in l]
    cols.append((name, len(rs), [100 * sum(r["force"]["harvested"] for r in rs) / gained] +
                 [100 * sum(r["winner"] == f for r in rs) / len(rs) for f in ("kingdom", "beasts", "candlewake")] + [float(m.group(1)) for m in duel]))
PANELS = [("Harvest's share of the force", "aim: about 20% (shaded 15-25)", (15, 25)), ("Crown win", "games of three, band 25-42%", (25, 42)),
          ("Clans win", "games of three, band 25-42%", (25, 42)), ("Candlewake win", "games of three, band 25-42%", (25, 42)),
          ("Crown win", "one on one, band 40-60%", (40, 60)), ("Clans win", "one on one, band 40-60%", (40, 60))]
MAX, W, RH, TOP, LEFT = 75, 215, 62, 150, 210
svg = []
t = lambda x, y, s, size=15, c="#52514e", w=400, a="start": svg.append('<text x="%g" y="%g" font-size="%g" fill="%s" font-weight="%d" text-anchor="%s">%s</text>' % (x, y, size, c, w, a, s))
t(24, 40, "The harvest designs against today's game", 24, "#0b0b0b", 700)
t(24, 66, "The computer in every seat, seeds from 1. One on one, 60 games a pair, is against the Candlewake. Luck moves a win rate about 4 points at 120 games, 6 at 60.", 15)
H = TOP + RH * len(cols) + 40
for i, (name, n, v) in enumerate(cols):
    y = TOP + RH * i
    t(24, y + 25, name, 17, "#0b0b0b", 700)
    t(24, y + 45, "%d games of three" % n, 13)
for p, (title, sub, band) in enumerate(PANELS):
    x0 = LEFT + p * (W + 34)
    k = W / MAX
    t(x0, 108, title, 16, "#0b0b0b", 700)
    t(x0, 129, sub, 13)
    svg.append('<rect x="%g" y="%g" width="%g" height="%g" fill="#e9e7e1"/>' % (x0 + band[0] * k, TOP - 6, (band[1] - band[0]) * k, RH * len(cols)))
    svg.append('<line x1="%g" x2="%g" y1="%g" y2="%g" stroke="#b9b7b0"/>' % (x0, x0, TOP - 6, TOP - 6 + RH * len(cols)))
    for i, (name, n, v) in enumerate(cols):
        if p >= len(v):
            t(x0 + 8, TOP + RH * i + 30, "not run", 14)
            continue
        y, w = TOP + RH * i + 13, max(5, v[p] * k)
        svg.append('<path d="M%g %g h%g a4 4 0 0 1 4 4 v14 a4 4 0 0 1 -4 4 h-%g z" fill="#2a78d6"/>' % (x0, y, w - 4, w - 4))
        t(x0 + w + 7, y + 17, "%.0f%%" % v[p], 16, "#0b0b0b", 700)
width = LEFT + len(PANELS) * (W + 34) + 10
html = '<body style="margin:0;background:#fcfcfb"><svg width="%d" height="%d" font-family="system-ui,DejaVu Sans,sans-serif">%s</svg>' % (width, H, "".join(svg))
with tempfile.TemporaryDirectory() as d:
    open(d + "/c.html", "w").write(html)
    open(d + "/c.js", "w").write("const{chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:%d,height:%d},deviceScaleFactor:1.3});await p.goto('file://%s/c.html');await p.screenshot({path:'%s',type:'jpeg',quality:90});await b.close()})()" % (width, H, d, out))
    subprocess.run(["node", d + "/c.js"], check=True)
print(out, os.path.getsize(out) // 1024, "KB")
