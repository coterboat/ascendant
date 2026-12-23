#!/usr/bin/env python3
"""How the factions line up over three_way.gd rows (bench.sh 3w): python3 tools/autoplay/lineup.py LABEL=OUTDIR [LABEL=OUTDIR ...]
One block a folder and one pooled: wins by faction with 95% ranges (Wilson), wins by seat, median length, unfinished at the cap,
who went out first, and the provinces each faction held after turns 10 and 20 (mean; a faction already out counts as 0)."""
import glob, json, math, sys
from statistics import median, mean
F = ["kingdom", "beasts", "candlewake"]
N = {"kingdom": "Crown", "beasts": "Clans", "candlewake": "Candlewake"}

def wilson(k, n, z=1.96):
    if n == 0: return (0, 0)
    p = k / n; d = 1 + z * z / n
    c = (p + z * z / (2 * n)) / d; h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return (100 * (c - h), 100 * (c + h))

def load(d):
    rows = []
    for f in sorted(glob.glob(d + "/3w_*.jsonl")):
        rows += [json.loads(l) for l in open(f) if l.strip().endswith("}")]
    return rows

def block(label, rows):
    n = len(rows)
    out = ["### %s: %d games" % (label, n), ""]
    wins = {f: sum(1 for r in rows if r.get("winner") == f) for f in F}
    draws = sum(1 for r in rows if r.get("draw")); cap = sum(1 for r in rows if not r["finished"])
    out.append("| faction | wins | share | 95% range | out first | provinces after turn 10 | after turn 20 |")
    out.append("|---|---|---|---|---|---|---|")
    first = {f: 0 for f in F}
    for r in rows:
        fl = sorted(r.get("fallen", []), key=lambda x: x["turn"])
        if fl: first[fl[0]["faction"]] += 1
    def land(t):
        got = {f: [] for f in F}
        for r in rows:
            c = r.get("curve", [])
            if len(c) >= t:
                for i, f in enumerate(F): got[f].append(c[t - 1][i][0])
        return got
    l10, l20 = land(10), land(20)
    for f in F:
        lo, hi = wilson(wins[f], n)
        out.append("| %s | %d | %.0f%% | %.0f-%.0f%% | %d | %.1f | %.1f |" % (N[f], wins[f], 100 * wins[f] / n, lo, hi, first[f],
            mean(l10[f]) if l10[f] else 0, mean(l20[f]) if l20[f] else 0))
    seats = [0, 0, 0]
    for r in rows:
        if r.get("winner"): seats[r["seats"].index(r["winner"])] += 1
    out += ["", "- Wins by seat: %d / %d / %d. Draws %d. Unfinished at the cap: %d." % (seats[0], seats[1], seats[2], draws, cap),
        "- Median length %s turns (all games; shortest %d, longest %d). Won by land: %d." % (median(r["turns"] for r in rows),
            min(r["turns"] for r in rows), max(r["turns"] for r in rows), sum(1 for r in rows if r.get("by_land"))),
        "- Games that reached turn 10: %d; turn 20: %d." % (len(l10[F[0]]), len(l20[F[0]])),
        "- Problems: %d rule violations, %d errors." % (sum(int(r.get("violations", 0)) for r in rows), sum(int(r.get("errors", 0)) for r in rows)), ""]
    return "\n".join(out)

if __name__ == "__main__":
    pooled = []
    for arg in sys.argv[1:]:
        label, d = arg.split("=", 1)
        rows = load(d); pooled += rows
        print(block(label, rows))
    if len(sys.argv) > 2:
        print(block("pooled", pooled))
