#!/usr/bin/env python3
"""The balance ledger (balance-ledger/README.md): one line for every row of games anyone benches, kept for good.

A line says when it ran, on what code, under which conditions, and what came of it. check.py appends by itself; a lane with its
own recorder calls append_rows() or the command line:

   python3 tools/balance/ledger.py add FILE.jsonl[.gz] --map noonfork [--rules "ASCENDANT_X=1 ..."] [--tier NAME] [--note TEXT]

This module is the one place that knows the line's shape (SCHEMA). Nothing here plays a game or changes a rule."""
import datetime, gzip, hashlib, json, math, os, subprocess, sys
from statistics import median

SCHEMA = 1
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEDGER = os.path.join(ROOT, "balance-ledger", "ledger.jsonl")
UNKNOWN = "unknown"
CODE_DIRS = ["rules", "ai", "data", "tools/autoplay"]
# keys of a game row that describe that one game, not the conditions it was played under
PER_GAME = {"seed", "winner", "winner_seat", "turns", "ms", "finished", "draw", "by_land", "violations", "errors", "path_total",
            "tree_total", "strong", "seats", "head", "by_rite", "rites", "land_id"}


def sh(*args):
    return subprocess.run(args, cwd=ROOT, capture_output=True, text=True).stdout.strip()


def wilson(k, n, z=1.96):
    if n == 0:
        return 0.0, 1.0
    p = k / n
    d = 1 + z * z / n
    c = (p + z * z / (2 * n)) / d
    h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return max(0.0, c - h), min(1.0, c + h)


def read_games(path):
    op = gzip.open if path.endswith(".gz") else open
    out = []
    with op(path, "rt") as f:
        for line in f:
            line = line.strip()
            if line.startswith("{") and line.endswith("}"):
                try:
                    out.append(json.loads(line))
                except ValueError:
                    pass
    return out


def _decided(g):
    w = g.get("winner")
    rows = g.get("rows")
    if not w or not rows or w not in rows[-1] or "land" not in rows[-1][w]:
        return None
    t = len(rows)
    for i in range(len(rows) - 1, -1, -1):
        r = rows[i]
        if w in r and r[w]["land"] >= max(v["land"] for v in r.values()):
            t = i + 1
        else:
            break
    return t


def _med(xs):
    xs = [x for x in xs if x is not None]
    return median(xs) if xs else None


def games_hash(games):
    """The same games give the same hash, wherever the file sits: the reader counts a set of games once."""
    key = sorted((g.get("seed"), ",".join(g.get("seats", [])), g.get("winner") or "", g.get("turns")) for g in games)
    return hashlib.sha1(json.dumps(key).encode()).hexdigest()[:16]


def _leader(row):
    """Who alone holds the most land in a turn's row, or None."""
    top = max(v["land"] for v in row.values())
    who = [f for f, v in row.items() if v["land"] == top]
    return who[0] if len(who) == 1 else None


def late_changes(games):
    """How many games had, after turn 20, another faction alone in the lead than the one that led at turn 20 (or first after it)."""
    n = 0
    for g in games:
        leads = [x for x in (_leader(r) for r in g["rows"][19:]) if x]
        n += int(any(x != leads[0] for x in leads[1:])) if leads else 0
    return n


def rites_of(games):
    """The Ascensions of a set of games (pace_trace.gd's "rites"): how many games saw one, the median turn of the first, how many began,
    were broken (by whom) and were finished. "land_lead": how many of those begun were begun by the faction with the most land."""
    ev = [(g, e) for g in games for e in g.get("rites", [])]
    began = [e for _, e in ev if e["event"] == "began"]
    broken = [e for _, e in ev if e["event"] == "broken"]
    by = {}
    for e in broken:
        k = e["by"] or e["why"]
        by[k] = by.get(k, 0) + 1
    firsts = [min(e["turn"] for e in g["rites"] if e["event"] == "began") for g in games if any(e["event"] == "began" for e in g.get("rites", []))]
    marches = [e for _, e in ev if e["event"] == "march"]
    return {"games": len(firsts), "first_turn": _med(firsts), "began": len(began), "began_by_leader": sum(1 for e in began if e["land"] >= e["lead"]),
            "broken": len(broken), "broken_by": by, "done": sum(1 for _, e in ev if e["event"] == "done"), "marches": len(marches),
            "assaults": sum(1 for _, e in ev if e["event"] == "assault"), "assaults_won": sum(1 for _, e in ev if e["event"] == "assault" and not e["held"]),
            "marches_beaten": sum(1 for e in marches if e["held"])}


def summarize(games):
    """The results half of a line, from game rows of any recorder that has seed, seats and winner. What a recorder did not
    write is None (null), never a guess."""
    n = len(games)
    factions = sorted({f for g in games for f in g.get("seats", [])})
    seats = max((len(g.get("seats", [])) for g in games), default=0)
    wins = {f: sum(1 for g in games if g.get("winner") == f) for f in factions}
    played = {f: sum(1 for g in games if f in g.get("seats", [])) for f in factions}
    by_seat = {str(k + 1): 0 for k in range(seats)}
    faction_seat = {f: {str(k + 1): [0, 0] for k in range(seats)} for f in factions}  # [wins, games] in that seat
    for g in games:
        for k, f in enumerate(g.get("seats", [])):
            faction_seat[f][str(k + 1)][1] += 1
            if g.get("winner") == f:
                by_seat[str(k + 1)] += 1
                faction_seat[f][str(k + 1)][0] += 1
    have_finished = all("finished" in g for g in games)
    out_first = None
    if any(isinstance(g.get("fallen"), list) for g in games):
        out_first = {f: 0 for f in factions}
        for g in games:
            fallen = sorted([o for o in (g.get("fallen") if isinstance(g.get("fallen"), list) else []) if isinstance(o, dict)],
                            key=lambda o: o.get("turn", 0))
            if fallen and fallen[0].get("faction") in out_first:
                out_first[fallen[0]["faction"]] += 1
    traced = [g for g in games if g.get("rows") and isinstance(g["rows"][0], dict)
              and all(isinstance(v, dict) and "land" in v for v in g["rows"][0].values())]
    res = {"games": n, "players": seats, "wins": wins, "played": played, "wins_by_seat": by_seat, "faction_seat": faction_seat,
           "decisive": sum(1 for g in games if g.get("winner")), "draws": sum(1 for g in games if g.get("draw")),
           "unfinished": sum(1 for g in games if not g["finished"]) if have_finished else None,
           "by_land": sum(1 for g in games if g.get("by_land")) if any("by_land" in g for g in games) else None,
           "median_turns": _med([g.get("turns") for g in games]), "out_first": out_first,
           "problems": sum(int(g.get("violations", 0) or 0) + int(g.get("errors", 0) or 0) for g in games)
           if any("violations" in g or "errors" in g for g in games) else None,
           "decided": None, "rival_battles": None, "quiet_last_third": None, "leader12": None, "at10": None, "at20": None}
    if any(g.get("rites") for g in games):
        res["rites"] = rites_of(games)
    if traced and len(traced) == n:
        res["decided"] = _med([_decided(g) for g in games])
        if all("rival" in v for v in traced[0]["rows"][0].values()):
            res["rival_battles"] = _med([sum(v["rival"] for r in g["rows"] for v in r.values()) / 2.0 for g in games])
            quiet = []
            for g in games:
                last = g["rows"][(2 * len(g["rows"])) // 3:]
                quiet.append(sum(1 for r in last if all(v["rival"] == 0 and v.get("hold", 0) == 0 for v in r.values())) / max(1, len(last)))
            res["quiet_last_third"] = round(100.0 * sum(quiet) / n, 1)
            calm = [g["rows"][(2 * len(g["rows"])) // 3:] for g in games]  # late turns with no battle between RIVALS (a fight with neutrals is still calm)
            res["no_rival_last_third"] = round(100.0 * sum(sum(1 for r in last if all(v["rival"] == 0 for v in r.values())) / max(1, len(last)) for last in calm) / n, 1)
            res["lead_change_after_20"] = late_changes(games)
        lead, tot = 0.0, 0
        for g in games:
            if len(g["rows"]) >= 12 and g.get("winner"):
                r = g["rows"][11]
                top = max(v["land"] for v in r.values())
                leaders = [f for f, v in r.items() if v["land"] == top]
                tot += 1
                lead += (1.0 / len(leaders)) if g["winner"] in leaders else 0.0
        res["leader12"] = {"games": tot, "wins": round(lead, 2)} if tot else None
        for t, key in ((10, "at10"), (20, "at20")):
            alive = [g for g in games if len(g["rows"]) >= t]
            if alive:
                res[key] = {"games": len(alive)}
                for f in factions:
                    vs = [g["rows"][t - 1][f] for g in alive if f in g["rows"][t - 1]]
                    if vs:
                        res[key][f] = {"land": round(sum(v["land"] for v in vs) / len(vs), 2),
                                       "income": round(sum(v["income"] for v in vs) / len(vs), 1) if "income" in vs[0] else None}
    return res


def row_conditions(games):
    """Conditions the game rows themselves carry: every scalar key that is the same in all of them (a recorder's "pace", "map",
    "neutrals", "curve"...), and the "conditions" dictionary pace_trace.gd writes from the game's own flags."""
    out = {}
    if not games:
        return out
    for k, v in games[0].items():
        if k in PER_GAME or not isinstance(v, (str, bool, int)) or isinstance(v, float):
            continue
        if all(g.get(k) == v for g in games):
            out[k] = v
    cond = games[0].get("conditions")
    if isinstance(cond, dict) and all(g.get("conditions") == cond for g in games):
        out.update(cond)
    return out


def code_state():
    dirty = bool(sh("git", "status", "--porcelain", "--", *CODE_DIRS))
    trees = sh("git", "rev-parse", *["HEAD:" + d for d in CODE_DIRS])
    return {"commit": sh("git", "rev-parse", "--short=10", "HEAD") or UNKNOWN,
            "code": hashlib.sha1(trees.encode()).hexdigest()[:12] if trees else UNKNOWN,
            "data_version": (sh("git", "rev-parse", "--short=10", "HEAD:data") or UNKNOWN),
            "branch": sh("git", "rev-parse", "--abbrev-ref", "HEAD") or UNKNOWN, "dirty": dirty}


def seed_range(games):
    seeds = sorted(g["seed"] for g in games if "seed" in g)
    if not seeds:
        return UNKNOWN
    once = sorted(set(seeds))
    if len(once) < len(seeds) and once == list(range(once[0], once[-1] + 1)) and len(seeds) % len(once) == 0:
        return "%d-%d, each %d times" % (once[0], once[-1], len(seeds) // len(once))  # several pairings or seat orders in one file
    return "%d-%d" % (seeds[0], seeds[-1]) if seeds == list(range(seeds[0], seeds[-1] + 1)) else ",".join(str(s) for s in seeds)


def make_line(games, map_id, env=None, tier=UNKNOWN, label="", source="check", code=None, when=None, extra_conditions=None,
              note="", fresh=None, stopped_early=False, origin=None):
    """One ledger line (a dict). `env` is every ASCENDANT_ switch in force ({} for none, None for unknown)."""
    code = code or code_state()
    cond = row_conditions(games)
    cond.update(extra_conditions or {})
    seats = [g.get("seats") for g in games]
    rotation = UNKNOWN
    if seats and all(seats):
        orders = len({tuple(s) for s in seats})
        rotation = "one order" if orders == 1 else "%d seat orders" % orders
    line = {"v": SCHEMA, "when": when or datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "source": source, "backfilled": source == "backfill", "tier": tier, "label": label, "map": map_id or UNKNOWN,
            "seeds": seed_range(games), "seat_rotation": rotation, "games_hash": games_hash(games),
            "env": env if env is not None else UNKNOWN, "conditions": cond, "stopped_early": stopped_early, "note": note}
    line.update(code)
    if fresh is not None:
        line["played_now"] = fresh
    if origin:
        line["origin"] = origin
    line["results"] = summarize(games)
    return line


# --- duel reports (pairs.gd's pair matrix, as the lanes filed it: a table, not the games) ---------------------------------------

REPORT_NAMES = {"Aurel Crown": "kingdom", "Thornmane Clans": "beasts", "Candlewake": "candlewake"}


def _count_from_share(pct, n):
    """The one whole number of wins that a rounded percentage of n games can mean, or None when more than one fits."""
    fits = [k for k in range(n + 1) if n and int(round(100.0 * k / n)) == pct or (n and int(100.0 * k / n + 0.5) == pct)]
    fits = sorted(set(fits))
    return fits[0] if len(fits) == 1 else None


def duel_report_results(text):
    """The pairings of a pair-matrix report (markdown), each as the results half of a line: [(label, results, seeds, says)].
    A report holds counts and a rounded win share, not the games: wins are set only where the share fits one whole number,
    and what a report does not hold (length of every game, decided turn, battles) is None."""
    import re
    head = re.search(r"### The pair matrix[^:]*: (.*?)(?:, seeds (\d+-\d+))?\s*$", text, re.M)
    says = head.group(1).strip() if head else UNKNOWN
    seeds = head.group(2) if head and head.group(2) else UNKNOWN
    out = []
    cur = None
    for raw in text.splitlines():
        cells = [c.strip() for c in raw.strip().strip("|").split("|")]
        if len(cells) < 7 or not raw.strip().startswith("|"):
            continue
        m = re.match(r"\*\*(.+?) - (.+?)\*\* \(both orders\)", cells[0])
        share = re.match(r"(.+?) (\d+)%", cells[3])
        if m and share and m.group(1) in REPORT_NAMES and m.group(2) in REPORT_NAMES:
            a, b = REPORT_NAMES[m.group(1)], REPORT_NAMES[m.group(2)]
            games, decisive = int(cells[1]), int(cells[2])
            cur = {"a": a, "b": b, "games": games, "decisive": decisive, "share": int(share.group(2)), "draws": int(cells[4]),
                   "unfinished": int(cells[5]), "median": float(cells[6]) if cells[6].replace(".", "").isdigit() else None, "seats": {}}
            out.append(cur)
            continue
        m = re.match(r"(.+?) first, (.+?) second", cells[0])
        if m and cur and share and m.group(1) in REPORT_NAMES:
            first = REPORT_NAMES[m.group(1)]
            who = REPORT_NAMES.get(share.group(1))
            games, decisive = int(cells[1]), int(cells[2])
            k = _count_from_share(int(share.group(2)), decisive)
            cur["seats"][first] = {"games": games, "decisive": decisive, "wins_of": who, "wins": k, "share": int(share.group(2))}
    res = []
    for p in out:
        a, b = p["a"], p["b"]
        sa, sb = p["seats"].get(a), p["seats"].get(b)  # a seated first; b seated first: both give a's wins
        wins = None
        faction_seat = None
        by_seat = None
        if sa and sb and sa["wins"] is not None and sb["wins"] is not None and sa["wins_of"] == a and sb["wins_of"] == a:
            wa1, wa2 = sa["wins"], sb["wins"]
            wins = {a: wa1 + wa2, b: (sa["decisive"] - wa1) + (sb["decisive"] - wa2)}
            faction_seat = {a: {"1": [wa1, sa["games"]], "2": [wa2, sb["games"]]},
                            b: {"1": [sb["decisive"] - wa2, sb["games"]], "2": [sa["decisive"] - wa1, sa["games"]]}}
            by_seat = {"1": wa1 + (sb["decisive"] - wa2), "2": wa2 + (sa["decisive"] - wa1)}
        elif _count_from_share(p["share"], p["decisive"]) is not None:
            k = _count_from_share(p["share"], p["decisive"])
            wins = {a: k, b: p["decisive"] - k}
        results = {"games": p["games"], "players": 2, "wins": wins if wins else {a: None, b: None}, "played": {a: p["games"], b: p["games"]},
                   "wins_by_seat": by_seat, "faction_seat": faction_seat, "decisive": p["decisive"], "draws": p["draws"],
                   "unfinished": p["unfinished"], "by_land": None, "median_turns": None, "median_decisive_turns": p["median"],
                   "out_first": None, "problems": None, "decided": None, "rival_battles": None, "quiet_last_third": None,
                   "leader12": None, "at10": None, "at20": None, "share_reported": {a: p["share"]}}
        res.append(("%s v %s" % (a, b), results, seeds, says))
    return res


def report_line(label, results, seeds, says, map_id, env, code, when, origin, extra_conditions=None, note=""):
    """A ledger line for one pairing of a duel report (source "backfill", from_report true)."""
    cond = {"report_says": says}
    cond.update(extra_conditions or {})
    key = json.dumps([label, seeds, results["games"], results["decisive"], results["share_reported"], results["unfinished"],
                      results["median_decisive_turns"], results["faction_seat"]], sort_keys=True)
    line = {"v": SCHEMA, "when": when, "source": "backfill", "backfilled": True, "from_report": True, "tier": UNKNOWN, "label": label,
            "map": map_id, "seeds": seeds, "seat_rotation": "2 seat orders" if results["faction_seat"] else UNKNOWN,
            "games_hash": "r" + hashlib.sha1(key.encode()).hexdigest()[:15], "env": env, "conditions": cond, "stopped_early": False,
            "note": note, "origin": origin, "results": results}
    line.update(code)
    return line


def read_ledger(path=None):
    path = path or LEDGER
    if not os.path.exists(path):
        return []
    out = []
    with open(path) as f:
        for raw in f:
            raw = raw.strip()
            if raw:
                out.append(json.loads(raw))
    return out


def append(line, path=None):
    """Appends one line; never rewrites what is there. Returns False (and writes nothing) when the very same row of games on
    the same code and conditions is already in the ledger and nothing was played now."""
    path = path or LEDGER
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if not line.get("played_now"):
        for old in read_ledger(path):
            if all(old.get(k) == line.get(k) for k in ("games_hash", "code", "map", "env", "tier", "dirty")):
                return False
    with open(path, "a") as f:
        f.write(json.dumps(line, sort_keys=True, separators=(",", ":")) + "\n")
    return True


def ascendant_env(env=None):
    env = os.environ if env is None else env
    return {k: v for k, v in sorted(env.items()) if k.startswith("ASCENDANT_")}


def main(argv):
    if len(argv) < 2 or argv[0] != "add":
        print(__doc__)
        return 2
    opt = {"--map": "", "--rules": "", "--tier": "lane", "--note": "", "--label": ""}
    files = []
    i = 1
    while i < len(argv):
        if argv[i] in opt:
            opt[argv[i]] = argv[i + 1]
            i += 2
        else:
            files.append(argv[i])
            i += 1
    games = [g for f in files for g in read_games(f)]
    env = dict(p.partition("=")[::2] for p in opt["--rules"].split())
    env.update(ascendant_env())
    line = make_line(games, opt["--map"] or str(row_conditions(games).get("map", UNKNOWN)), env=env, tier=opt["--tier"], label=opt["--label"],
                     source="lane", note=opt["--note"], fresh=len(games))
    append(line)
    print("ledger: 1 line, %d games, %s" % (len(games), LEDGER))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
