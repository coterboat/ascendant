#!/usr/bin/env python3
"""Reads host_trace.gd rows of the same seeds under different Candlewake builds, side by side (12-22: why does Mother Tallow's preset win?).

    tools/autoplay/kits.py NAME=FILE[,FILE...] NAME=FILE[,FILE...] ...
Only seeds every column has are read, so a run still going stays a fair comparison.
"""
import glob, json, statistics as st, sys
W = "candlewake"
cols = {}
for a in sys.argv[1:]:
    n, p = a.split("=")
    cols[n] = {r["seed"]: r for g in p.split(",") for f in glob.glob(g) for r in (json.loads(l) for l in open(f) if l.strip())}
seeds = set.intersection(*[set(c) for c in cols.values()])
m = lambda v: st.mean(v) if v else 0
rival = lambda b: any(s not in (W, "independents") for s in b["sides"])


def at(rs, k, t):
    return m([r["turns"][t - 1][k] for r in rs if len(r["turns"]) >= t])


def share(rs, place, a, b):
    ts = [t["ruler"] for r in rs for t in r["turns"][a - 1:b] if t["land"] > 0]
    return 100 * m([x == place for x in ts])


rows = [("games (same seeds)", lambda rs: "%d" % len(rs)),
        ("won", lambda rs: "%d (%.0f%%)" % (sum(r["winner"] == W for r in rs), 100 * m([r["winner"] == W for r in rs]))),
        ("capital lost; median turn", lambda rs: (lambda f: "%d; %s" % (len(f), st.median(f) if f else "-"))([x["turn"] for r in rs for x in r["falls"] if x["faction"] == W])),
        ("first one out", lambda rs: "%d" % sum(bool(r["falls"]) and r["falls"][0]["faction"] == W for r in rs))]
for k, name, f in [("host", "regulars", "%.0f"), ("land", "provinces", "%.1f"), ("income", "income", "%.0f"), ("armies", "armies", "%.1f"), ("home", "regulars in the capital", "%.0f"), ("gold", "gold unspent", "%.0f")]:
    rows.append((name + " at turn 5 / 10 / 15 / 20", lambda rs, k=k, f=f: " / ".join(f % at(rs, k, t) for t in (5, 10, 15, 20))))
rows += [
    ("recruits a turn, turns 1-10 / 11-20", lambda rs: " / ".join("%.1f" % m([t["recruited"] for r in rs for t in r["turns"][a:b]]) for a, b in ((0, 10), (10, 20)))),
    ("gold spent on them a turn, turns 1-10 / 11-20", lambda rs: " / ".join("%.0f" % m([t["spent"] for r in rs for t in r["turns"][a:b]]) for a, b in ((0, 10), (10, 20)))),
    ("ruler at home / with an army / alone / dead, turns 1-20", lambda rs: " / ".join("%.0f%%" % share(rs, p, 1, 20) for p in ("home", "army", "alone", "dead"))),
    ("ruler's deaths a game", lambda rs: "%.1f" % m([len(r["ruler_deaths"]) for r in rs])),
    ("ruler's deaths by turn 10, a game", lambda rs: "%.1f" % m([sum(t <= 10 for t in r["ruler_deaths"]) for r in rs])),
    ("battles over Free Holds by turn 10: fought, won", lambda rs: (lambda b: "%.1f, %.0f%%" % (len(b) / len(rs), 100 * m([x["winner"] == W for x in b])))([b for r in rs for b in r["battles"] if W in b["sides"] and not rival(b) and b["turn"] <= 10])),
    ("battles with rivals, turns 1-20: fought, won", lambda rs: (lambda b: "%.1f, %.0f%%" % (len(b) / len(rs), 100 * m([x["winner"] == W for x in b])))([b for r in rs for b in r["battles"] if W in b["sides"] and rival(b) and b["turn"] <= 20])),
    ("...of them with the ruler in it", lambda rs: (lambda b: "%.0f%%" % (100 * m([x["led"] for x in b])))([b for r in rs for b in r["battles"] if W in b["sides"] and rival(b) and b["turn"] <= 20])),
    ("Golden / Red Wake", lambda rs: "%d / %d" % (sum("golden" in r["branch"] for r in rs), sum("red" in r["branch"] for r in rs))),
    ("Wickwardens in the host at turn 15", lambda rs: (lambda x: "%.0f%%" % (100 * sum(a for a, _ in x) / max(1, sum(b for _, b in x))))([(t["mix"].get("wickwardens", 0), sum(t["mix"].values())) for r in rs for t in r["turns"][14:15]]))]
print("| | " + " | ".join(cols) + " |\n|---|" + "---|" * len(cols))
for name, f in rows:
    print("| %s | %s |" % (name, " | ".join(f([c[s] for s in sorted(seeds)]) if seeds else "-" for c in cols.values())))
