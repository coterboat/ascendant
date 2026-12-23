#!/usr/bin/env python3
"""The pace tables of docs/cloud-run-1222-pace.md, from pace_trace.gd's lines.
   python3 tools/autoplay/pace_report.py LABEL FILE.jsonl [FILE.jsonl ...] [--totals=PATH,TREE]
Research: a faction's tree is 6 path nodes it can reach (2 of the 8 close with the Oath) and 7 arcana nodes (one greater working closes too), 13 in all.
"Decided": the first turn from which the winner held the most land (alone or level) at every later turn end."""
import json, sys
from statistics import median

FACTIONS = ["kingdom", "beasts", "candlewake"]
NAMES = {"kingdom": "Crown", "beasts": "Clans", "candlewake": "Candlewake"}
PATH, ARCANA = 6, 7
TOTALS = [100, 215]  # research for the path and for the whole tree, for rows that don't carry them (--totals=PATH,TREE)


def med(xs):
    xs = [x for x in xs if x is not None]
    return "-" if not xs else ("%g" % median(xs))


def first(rows, fid, test):
    for i, r in enumerate(rows):
        if fid in r and test(r[fid]):
            return i + 1
    return None


def load(files):
    out = []
    for f in files:
        for line in open(f):
            if line.strip():
                out.append(json.loads(line))
    return out


def marks(g, fid):
    rows = g["rows"]
    return {
        "first": first(rows, fid, lambda v: v["path"] + v["arcana"] >= 1),
        "oath": first(rows, fid, lambda v: v["oath"] >= 1),
        "trans": first(rows, fid, lambda v: v["trans"] >= 1),
        "half": first(rows, fid, lambda v: v["path"] + v["arcana"] >= (PATH + ARCANA) // 2),
        "path": first(rows, fid, lambda v: v["path"] >= PATH),
        "all": first(rows, fid, lambda v: v["path"] + v["arcana"] >= PATH + ARCANA),
        "rival": first(rows, fid, lambda v: v["rival"] >= 1),
        "hold": first(rows, fid, lambda v: v["hold"] >= 1),
        "done_end": rows[-1][fid]["path"] + rows[-1][fid]["arcana"] if fid in rows[-1] else None,
    }


def path_first(g, fid):
    """When a seat that takes the path first, then the spells, would be done, from the research this seat made each turn."""
    need_path, need_all = g.get("path_total", TOTALS[0]), g.get("tree_total", TOTALS[1])
    made, path, done = 0, None, None
    for i, r in enumerate(g["rows"]):
        made += r[fid]["rate"]
        if path is None and made >= need_path:
            path = i + 1
        if done is None and made >= need_all:
            done = i + 1
    return path, done


def decided(g):
    w = g["winner"]
    if not w:
        return None
    rows = g["rows"]
    t = len(rows)
    for i in range(len(rows) - 1, -1, -1):
        r = rows[i]
        if r[w]["land"] >= max(v["land"] for v in r.values()):
            t = i + 1
        else:
            break
    return t


def how(g):
    if g["draw"]:
        return "draw"
    if not g["finished"]:
        return "turn cap"
    if g.get("by_land"):
        return "land"
    return "capital" if len(g["seats"]) == 2 else "last standing"


def report(label, games):
    n = len(games)
    out = ["### %s (%d games)" % (label, n), ""]
    wins = {f: sum(1 for g in games if g["winner"] == f) for f in FACTIONS}
    played = {f: sum(1 for g in games if f in g["seats"]) for f in FACTIONS}
    out.append("Wins: " + ", ".join("%s %d of %d (%.1f%%)" % (NAMES[f], wins[f], played[f], 100.0 * wins[f] / played[f])
                                    for f in FACTIONS if played[f]) + ".")
    ends = {}
    for g in games:
        ends[how(g)] = ends.get(how(g), 0) + 1
    turns = sorted(g["turns"] for g in games)
    out.append("Length: median %g turns (quarter of games under %d, quarter over %d, longest %d). Decided: median turn %s. Ends: %s. Problems: %d." % (
        median(turns), turns[n // 4], turns[(3 * n) // 4], turns[-1], med([decided(g) for g in games]),
        ", ".join("%s %d" % kv for kv in sorted(ends.items(), key=lambda kv: -kv[1])), sum(g["violations"] + g["errors"] for g in games)))
    rej = {}
    for g in games:
        for key in ("rejections", "resolution_rejections"):
            for code, k in g.get(key, {}).items():
                rej[code] = rej.get(code, 0) + int(k)
    if rej:
        out.append("Orders refused: " + ", ".join("%s %d" % kv for kv in sorted(rej.items(), key=lambda kv: -kv[1])) + ".")
    out += ["", "| who | first node | Oath | transformation | half the tree | path done | all done | nodes at the end (of 13) | first fight with a rival | reached the transformation | finished the tree |", "|---|---|---|---|---|---|---|---|---|---|---|"]
    groups = [(NAMES[f], [(g, f) for g in games if f in g["seats"]]) for f in FACTIONS]
    groups = [x for x in groups if x[1]]
    groups.append(("the winner", [(g, g["winner"]) for g in games if g["winner"]]))
    strong = [(g, g["strong"]) for g in games if g.get("strong")]
    if strong:
        groups.append(("the strong seat", strong))
        groups.append(("the strong seat, when it won", [(g, f) for g, f in strong if g["winner"] == f]))
    for name, pairs in groups:
        ms = [marks(g, f) for g, f in pairs]
        k = len(ms)
        out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %d%% | %d%% |" % (
            name, med([m["first"] for m in ms]), med([m["oath"] for m in ms]), med([m["trans"] for m in ms]), med([m["half"] for m in ms]),
            med([m["path"] for m in ms]), med([m["all"] for m in ms]), med([m["done_end"] for m in ms]), med([m["rival"] for m in ms]),
            100 * sum(1 for m in ms if m["trans"]) // k, 100 * sum(1 for m in ms if m["all"]) // k))
    out += ["", "Medians over the games where it happened; the last two columns say in how many it did.", "",
            "Taken path first, then the spells (as a person might), from the research each seat really made:", "",
            "| who | path done | everything done | finished it |", "|---|---|---|---|"]
    for name, pairs in groups:
        pf = [path_first(g, f) for g, f in pairs]
        out.append("| %s | %s | %s | %d%% |" % (name, med([p[0] for p in pf]), med([p[1] for p in pf]), 100 * sum(1 for p in pf if p[1]) // len(pf)))
    out += ["",
            "| turn | " + " | ".join("%s land / income / gold unspent / army" % NAMES[f] for f in FACTIONS if played[f]) + " | winner land / income / army / research a turn / nodes |",
            "|---|" + "---|" * (sum(1 for f in FACTIONS if played[f]) + 1)]
    for t in [1, 3, 5, 8, 10, 12, 15, 20, 25, 30, 35, 40]:
        cells = []
        alive = [g for g in games if len(g["rows"]) >= t]
        if len(alive) < max(3, n // 10):
            break
        for f in [f for f in FACTIONS if played[f]]:
            vs = [g["rows"][t - 1][f] for g in alive if f in g["rows"][t - 1]]
            cells.append("%s / %s / %s / %s" % (med([v["land"] for v in vs]), med([v["income"] for v in vs]), med([v["gold"] for v in vs]), med([v["army"] for v in vs])))
        ws = [g["rows"][t - 1][g["winner"]] for g in alive if g["winner"]]
        cells.append("%s / %s / %s / %s / %s" % (med([v["land"] for v in ws]), med([v["income"] for v in ws]), med([v["army"] for v in ws]),
                                               med([v["rate"] for v in ws]), med([v["path"] + v["arcana"] for v in ws])))
        out.append("| %d (%d games) | %s |" % (t, len(alive), " | ".join(cells)))
    return "\n".join(out)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--totals=")]
    for a in sys.argv[1:]:
        if a.startswith("--totals="):
            TOTALS[:] = [int(x) for x in a.split("=")[1].split(",")]
    print(report(args[0], load(args[1:])))
