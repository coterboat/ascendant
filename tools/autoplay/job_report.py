#!/usr/bin/env python3
"""Reads job_trace.gd's rows: python3 tools/autoplay/job_report.py FILE.jsonl[.gz] [...]      one pooled report
Who won, land after turns 5/10/15/20/25, provinces taken and lost a turn by stretch, what the armies' worth was doing by stretch, why
(the share of turns a note of that kind was made), and rival battles: won, outnumbered in worth, led; and quiet late turns."""
import gzip, json, sys
from collections import Counter, defaultdict
from statistics import mean, median
F = ["kingdom", "beasts", "candlewake"]
N = {"kingdom": "Crown", "beasts": "Clans", "candlewake": "Candlewake"}
SPANS = [(1, 5), (6, 10), (11, 18), (19, 26), (27, 60)]
JOBS = ["rival", "hold", "take", "walk", "siege", "capital", "fort", "field"]


def load(files):
    out = []
    for f in files:
        with (gzip.open if f.endswith(".gz") else open)(f, "rt") as h:
            out += [json.loads(l) for l in h if l.strip().endswith("}")]
    return out


def report(G):
    fs = [f for f in F if any(f in g["seats"] for g in G)]
    print("%d games, median %g turns, unfinished %d, by land %d, problems %d" % (len(G), median(g["turns_n"] for g in G),
          sum(not g["finished"] for g in G), sum(bool(g["by_land"]) for g in G), sum(g["problems"] for g in G)))
    for f in fs:
        P = [g for g in G if f in g["seats"]]
        first = sum(1 for g in P if g["fallen"] and min(g["fallen"], key=lambda x: x["turn"])["faction"] == f)
        land = [mean([g["turns"][t - 1].get(f, {}).get("land", 0) for g in P if len(g["turns"]) >= t] or [0]) for t in (5, 10, 15, 20, 25)]
        print("%-10s won %d of %d (%.0f%%), out first %d | land at 5/10/15/20/25: %s" % (N[f], sum(g["winner"] == f for g in P), len(P),
              100 * sum(g["winner"] == f for g in P) / len(P), first, " ".join("%.1f" % x for x in land)))
    for f in fs:
        print("\n" + N[f])
        for a, b in SPANS:
            rows = [r[f] for g in G for r in g["turns"][a - 1:b] if f in r]
            if len(rows) < 10:
                continue
            n = len(rows)
            tot = sum(sum(r["job"].values()) for r in rows) or 1
            cap = [c for g in G for c in g["caps"] if a <= c[0] <= b]
            print("  t%d-%d (%d): worth %.0f gold %.0f hurt %.0f%% | armies %.1f in %.1f places, biggest %.1f units, unled %.0f%% | next door: holds %.1f open %.1f" % (
                a, b, n, tot / n, mean(r["gold"] for r in rows), 100 * mean(r["hurt"] for r in rows), mean(r["armies"] for r in rows),
                mean(r["places"] for r in rows), mean(r["big"] for r in rows), 100 * sum(r["unled"] for r in rows) / max(1, sum(r["led"] + r["unled"] for r in rows)),
                mean(r["near_hold"] for r in rows), mean(r["near_empty"] for r in rows)))
            print("     doing: " + ", ".join("%s %.0f%%" % (j, 100 * sum(r["job"].get(j, 0) for r in rows) / tot) for j in JOBS))
            print("     per 10 turns: took %.1f from Holds, %.1f from rivals; lost %.1f" % tuple(10 * x / n for x in (
                sum(c[1] == f and c[2] == "" for c in cap), sum(c[1] == f and c[2] != "" for c in cap), sum(c[2] == f for c in cap))))
            why = Counter(k for r in rows for k in r["why"])
            print("     why: " + ", ".join("%s %.0f%%" % (k, 100 * v / n) for k, v in why.most_common(12)))
    print("\nBattles")
    riv = [(g, b) for g in G for b in g["battles"] if len(b["s"]) == 2 and all(s["f"] in F for s in b["s"])]
    late = []
    for g in G:
        T = g["turns_n"]
        fought = {b["t"] for b in g["battles"]}
        last = range(2 * T // 3 + 1, T + 1)
        late.append(sum(t not in fought for t in last) / max(1, len(last)))
    print("  rival battles a game %.1f (median %g); quiet turns in the last third %.0f%%" % (len(riv) / len(G),
          median(sum(1 for b in g["battles"] if all(s["f"] in F for s in b["s"])) for g in G), 100 * mean(late)))
    for f in fs:
        mine = []
        for g, b in riv:
            for i in (0, 1):
                if b["s"][i]["f"] == f:
                    mine.append((b, b["s"][i], b["s"][1 - i]))
        if not mine:
            continue
        rate = lambda q: "%d/%d (%.0f%%)" % (sum(b["w"] == f for b, _, _ in q), len(q), 100 * sum(b["w"] == f for b, _, _ in q) / max(1, len(q)))
        out = [x for x in mine if x[1]["g"] < x[2]["g"]]
        att = [x for x in mine if not x[1]["d"]]
        gate = lambda q: "%.0f%%" % (100 * sum(x[1]["g"] < x[2]["g"] for x in q) / max(1, len(q)))
        holds = [b for g in G for b in g["battles"] if {f, "independents"} == {s["f"] for s in b["s"]}]
        print("  %-10s won %s | outnumbered in worth %d%% of all, %s of its attacks (%d) | led %s unled %s | worth lost to rivals a game %.0f units | Holds: %d fights, won %.0f%%" % (
            N[f], rate(mine), 100 * len(out) / len(mine), gate(att), len(att), rate([x for x in mine if x[1]["led"]]), rate([x for x in mine if not x[1]["led"]]),
            sum(x[1]["lost"] for x in mine) / len(G), len(holds), 100 * sum(b["w"] == f for b in holds) / max(1, len(holds))))
    if not riv or "j" not in riv[0][1]["s"][0]:
        return
    print("\nBattles fought outnumbered in worth (under four fifths of the enemy's): what that side's biggest armies there were ordered to do")
    for f in fs:
        jobs, where, lost = Counter(), Counter(), Counter()
        for g, b in riv:
            for i in (0, 1):
                a, o = b["s"][i], b["s"][1 - i]
                if a["f"] != f or a["g"] >= 0.8 * o["g"]:
                    continue
                j = max(a["j"], key=lambda k: a["j"][k]) if a["j"] else "none"
                jobs[j] += 1
                lost[j] += a["lost"]
                where["capital" if b["cap"] else "fort %d" % b["fort"] if b["fort"] else "open"] += 1
        print("  %-10s %.1f a game | %s | at: %s" % (N[f], sum(jobs.values()) / len(G), ", ".join("%s %d (%d units)" % (k, v, lost[k]) for k, v in jobs.most_common()),
              ", ".join("%s %d" % x for x in where.most_common())))
    print("\nLand lost, turns 11 to 26: taken by, kind, how long it was held")
    for f in fs:
        c = [x for g in G for x in g["caps"] if x[2] == f and 11 <= x[0] <= 26]
        if c and len(c[0]) > 4:
            print("  %-10s %.1f a game | to %s | forts %d%% | held 3 turns or fewer %d%%" % (N[f], len(c) / len(G), ", ".join("%s %d" % (N.get(k, k), v) for k, v in Counter(x[1] for x in c).items()),
                  100 * sum(x[3] > 0 for x in c) / len(c), 100 * sum(x[4] <= 3 for x in c) / len(c)))


if __name__ == "__main__":
    report(load(sys.argv[1:]))
