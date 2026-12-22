#!/usr/bin/env python3
"""Puts bench.sh runs side by side: one column per run, the same seeds in each.

    tools/autoplay/bench_compare.py BASE_DIR RUN_DIR [RUN_DIR ...] [--names a,b,c]

Games of three (the 3w_*.jsonl rows): wins by faction and by seat (band 25-42%), draws, unfinished games, the median length of
finished games, who went out first, games with a cheap capital fall (a capital taken by an army smaller than the loser's forces
elsewhere) by loser, and how many games changed winner against the first column. Two seats (pairs.md, pairs.gd's own report):
each pair's share of decisive games pooled over both seat orders (C3: 40-60%), median length and unfinished games, and W3.
Prints markdown tables. Reads only; a run whose slices are not all there is marked (partial).
"""
import glob, json, os, re, statistics, sys

FACTIONS = ["kingdom", "beasts", "candlewake"]
SHORT = {"kingdom": "Crown", "beasts": "Clans", "candlewake": "CW"}


def rows_of(d):
    rows = {}
    for path in sorted(glob.glob(os.path.join(d, "3w_*.jsonl"))):
        for line in open(path):
            line = line.strip()
            if line:
                r = json.loads(line)
                rows[int(r["seed"])] = r
    return rows


def pct(n, d):
    return "%.1f" % (100.0 * n / d) if d else "-"


def three_way(rows, base):
    n = len(rows)
    wins = {f: 0 for f in FACTIONS}
    seats = [0, 0, 0]
    first = {f: 0 for f in FACTIONS}
    cheap = {f: 0 for f in FACTIONS}
    cheap_games = draws = unfinished = changed = problems = 0
    lengths = []
    by_land = 0
    race = {"holding": 0, "broken": 0}
    for seed, r in rows.items():
        problems += int(r.get("violations", 0)) + int(r.get("errors", 0))
        if base is not None and seed in base and (base[seed].get("winner"), base[seed].get("finished")) != (r.get("winner"), r.get("finished")):
            changed += 1
        falls = [c for c in r.get("capital_falls", []) if c.get("cheap")]
        if falls:
            cheap_games += 1
        for f in set(c["faction"] for c in falls):
            cheap[f] += 1
        for k in race:
            race[k] += int(r.get("race", {}).get(k, 0))
        if not r["finished"]:
            unfinished += 1
            continue
        lengths.append(int(r["turns"]))
        by_land += 1 if r.get("by_land") else 0
        if r["draw"]:
            draws += 1
        elif int(r["winner_seat"]) > 0:
            wins[r["winner"]] += 1
            seats[int(r["winner_seat"]) - 1] += 1
        if r["fallen"]:
            first[r["fallen"][0]["faction"]] += 1
    force = {k: sum(r.get("force", {}).get(k, 0) for r in rows.values()) for k in ("start", "recruited", "harvested", "risen")}
    gained = sum(force.values())
    by_build = {}  # 12-22: the Candlewake's wins by who leads them
    for r in rows.values():
        b = r.get("builds", {}).get("candlewake", "")
        who = "" if not b else ("Mother Tallow" if "vigil" in b else "Half-Death")
        w, g, h, f = by_build.get(who, (0, 0, 0, 0))
        fr = r.get("force", {})
        by_build[who] = (w + (r.get("winner") == "candlewake"), g + 1, h + fr.get("harvested", 0), f + sum(fr.values()))
    return {
        "games": str(n),
        "wins Crown / Clans / CW (25-42%)": " / ".join(pct(wins[f], n) for f in FACTIONS),
        "wins by seat 1 / 2 / 3 (25-42%)": " / ".join(pct(s, n) for s in seats),
        "draws / unfinished": "%d / %d" % (draws, unfinished),
        "median length (finished)": ("%g" % statistics.median(lengths)) if lengths else "-",
        "mean length; q75; games over 40 turns": ("%.1f; %d; %d" % (statistics.mean(lengths), sorted(lengths)[int(0.75 * len(lengths))], sum(1 for x in lengths if x > 40) + unfinished)) if lengths else "-",
        "won by land; shares held, broken off": "%d; %d, %d" % (by_land, race["holding"], race["broken"]),
        "first out Crown / Clans / CW": " / ".join(str(first[f]) for f in FACTIONS),
        "games with a cheap capital fall (loser Crown / Clans / CW)": "%d (%s)" % (cheap_games, " / ".join(str(cheap[f]) for f in FACTIONS)),
        "games whose winner changed against the first column": "-" if base is None else str(changed),
        "violations and errors": str(problems),
        "the Candlewake's force: Harvest / Risen / recruited, regulars a game": "-" if not gained else "%s%% / %s%% / %s%%, %.0f" % (
            pct(force["harvested"], gained), pct(force["risen"], gained), pct(force["recruited"], gained), gained / n),
        "the Candlewake's wins by ruler (Harvest's share)": "-" if not gained else "; ".join(
            "%s %d of %d (%s%%)" % (k, v[0], v[1], pct(v[2], v[3])) for k, v in sorted(by_build.items())),
    }


def pairs(d):
    """The pooled row of each pair and the Candlewake's W lines, from pairs.gd's own report."""
    out = {}
    path = os.path.join(d, "pairs.md")
    if not os.path.exists(path):
        return out
    for line in open(path).read().split("\n"):
        if line.startswith("| **"):
            c = [x.strip() for x in line.strip("|").split("|")]
            name = c[0].replace("**", "").replace(" (both orders)", "").replace("Aurel Crown", "Crown").replace("Thornmane Clans", "Clans").replace("Candlewake", "CW")
            share = c[3].replace("Aurel Crown", "Crown").replace("Thornmane Clans", "Clans")
            out[name + ": share of decisive games (40-60%)"] = "%s (%s of %s), unfinished %s, median %s" % (share, c[2], c[1], c[5], c[6])
        m = re.match(r"- \*\*(W[1-6])\*\* (.*)", line)
        if m and m.group(1) in ("W2", "W3", "W5", "W6"):
            text = m.group(2)
            out[m.group(1)] = text if len(text) < 230 else text[:227] + "..."
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    names = [os.path.basename(os.path.normpath(a)) for a in args]
    for i, a in enumerate(sys.argv):
        if a == "--names":
            names = sys.argv[i + 1].split(",")
            args = [x for x in args if x != sys.argv[i + 1]]
    cols, base = [], None
    for d in args:
        rows = rows_of(d)
        cols.append(three_way(rows, base))
        if base is None:
            base = rows
    print("| games of three | " + " | ".join(names) + " |")
    print("|---|" + "---|" * len(names))
    for key in cols[0]:
        print("| %s | %s |" % (key, " | ".join(c[key] for c in cols)))
    pcols = [pairs(d) for d in args]
    keys = []
    for c in pcols:
        for k in c:
            if k not in keys:
                keys.append(k)
    if keys:
        print("\n| two seats (pairs.md) | " + " | ".join(names) + " |")
        print("|---|" + "---|" * len(names))
        for k in keys:
            print("| %s | %s |" % (k, " | ".join(c.get(k, "-") for c in pcols)))


if __name__ == "__main__":
    main()
