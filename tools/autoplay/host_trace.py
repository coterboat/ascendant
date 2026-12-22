#!/usr/bin/env python3
"""Reads host_trace.gd's rows: where the Candlewake's regulars come from, turn by turn, and where the dead lie.

    tools/autoplay/host_trace.py FILE.jsonl [FILE.jsonl ...]

"Force" is every regular the faction gained in a game: its start army, its recruits, the Harvest and the Risen (band W3's count).
"The dead" are the fighters that fell in battles: all of a losing side (its armies are destroyed), the winner's losses.
"""
import json, statistics, sys

W = "candlewake"
FREE = "independents"


def med(v):
    return statistics.median(v) if v else 0


def pct(a, b):
    return "%.1f%%" % (100.0 * a / b) if b else "-"


def main():
    rows = [json.loads(l) for p in sys.argv[1:] for l in open(p) if l.strip()]
    groups = [("all games", rows)] + [(b, [r for r in rows if r["build"] == b]) for b in sorted({r["build"] for r in rows})]
    print("| games | n | won | force a game | start | recruited | Harvest | Risen | host at the end (median) |\n|---|---|---|---|---|---|---|---|---|")
    for name, rs in groups:
        rec = sum(t["recruited"] for r in rs for t in r["turns"])
        har = sum(t["harvested"] for r in rs for t in r["turns"])
        ris = sum(t["risen"] for r in rs for t in r["turns"])
        sta = sum(r["start"] for r in rs)
        force = rec + har + ris + sta
        print("| %s | %d | %d | %.0f | %s | %s | %s | %s | %g |" % (name, len(rs), sum(r["winner"] == W for r in rs), force / max(1, len(rs)),
              pct(sta, force), pct(rec, force), pct(har, force), pct(ris, force), med([r["turns"][-1]["host"] for r in rs if r["turns"]])))
    print("\n| turns | games still on | recruited a turn | Harvest a turn | Risen a turn | host (median) | gold kept (median) | land (median) | battles of theirs a turn | won |\n|---|---|---|---|---|---|---|---|---|---|")
    for a, b in [(1, 5), (6, 10), (11, 15), (16, 20), (21, 30), (31, 60)]:
        ts = [t for r in rows for t in r["turns"][a - 1:b]]
        if not ts:
            continue
        bs = [x for r in rows for x in r["battles"] if a <= x["turn"] <= b and W in x["sides"]]
        n = len(ts)
        print("| %d-%d | %d | %.2f | %.2f | %.2f | %g | %g | %g | %.2f | %s |" % (a, b, sum(len(r["turns"]) >= a for r in rows),
              sum(t["recruited"] for t in ts) / n, sum(t["harvested"] for t in ts) / n, sum(t["risen"] for t in ts) / n,
              med([t["host"] for t in ts]), med([t["gold"] for t in ts]), med([t["land"] for t in ts]), len(bs) / n,
              pct(sum(x["winner"] == W for x in bs), len(bs))))
    games = max(1, len(rows))
    kinds = [("won over a rival, their ruler there", lambda x: x["winner"] == W and x["led"] and rival(x)),
             ("won over a rival, no ruler there", lambda x: x["winner"] == W and not x["led"] and rival(x)),
             ("won over a Free Hold, ruler there", lambda x: x["winner"] == W and x["led"] and not rival(x)),
             ("won over a Free Hold, no ruler there", lambda x: x["winner"] == W and not x["led"] and not rival(x)),
             ("lost by the Candlewake", lambda x: W in x["sides"] and x["winner"] != W),
             ("between others", lambda x: W not in x["sides"])]
    print("\n| battles | a game | the dead a game | of them the Candlewake's own | dead a battle (mean) |\n|---|---|---|---|---|")
    for name, test in kinds:
        bs = [x for r in rows for x in r["battles"] if test(x)]
        dead = sum(sum(x["fell"].values()) for x in bs)
        own = sum(x["fell"].get(W, 0) for x in bs)
        print("| %s | %.1f | %.1f | %.1f | %.1f |" % (name, len(bs) / games, dead / games, own / games, dead / max(1, len(bs))))


def rival(x):
    return any(s not in (W, FREE) for s in x["sides"])


main()
