#!/usr/bin/env python3
"""The shared balance check (docs/balance-testing.md): one tool, three tiers, every lane.

   python3 tools/balance/check.py smoke|check|full [--rules "ASCENDANT_X=1 ..."] [--label NAME] [--jobs N]
                                                  [--maps a,b] [--games N] [--no-stop] [--no-cache]
   python3 tools/balance/check.py report LABEL FILE.jsonl[.gz] [...]     one report line from rows you already have
   python3 tools/balance/check.py cost                                    seconds a game per map, from the cache

smoke   12 games of three on the first map. Passes on: no rule violations, no errors, games finish. No band is judged.
check   30 games of three on every map of the set. Run once, when a balance-affecting change is ready to report.
full    120 games of three on every map, and 60 duels a pair. The integration branch only.

Games are played by tools/autoplay/pace_trace.gd (one JSON line a game, with per-turn counts for every seat), in JOBS processes
over split seed ranges; rows are merged in seed order, so a run is the same whatever JOBS is. Every finished game is kept in
balance-cache/<code>/<rules>/<map>.jsonl.gz, where <code> is a hash of the committed rules, AI, data and autoplay tools: a game
already there is looked up, not played. Uncommitted changes in those folders turn the cache off for the run (it says so).
A map of the set that this tree does not have is skipped and named."""
import gzip, hashlib, json, math, os, re, subprocess, sys, tempfile, time
from statistics import median

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "autoplay"))
import pace_report  # decided(), the same reading every pace table uses
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ledger  # every row of games is written to balance-ledger/ledger.jsonl

FACTIONS = ["kingdom", "beasts", "candlewake"]
NAMES = {"kingdom": "Crown", "beasts": "Clans", "candlewake": "Candlewake"}
PAIRS = [("kingdom", "beasts"), ("kingdom", "candlewake"), ("beasts", "candlewake")]
# The map set, in order: maps made for three. A lane that adds a fixed map for three adds its MapRegistry id here.
MAPS = ["noonfork", "highnoon", "longmarch", "broadmead"]
DUEL_MAP = "isle"
# Generated lands for three, another land each game (its seed 1000 + the game's): small, medium, large. Not in the set; ask with --maps.
GENERATED = ["wilds3", "wilds3m", "wilds3l"]
BAND3 = (0.25, 0.40)   # a faction's share of games of three
BAND2 = (0.40, 0.60)   # the first-named faction's share of a pair's decisive duels
TIERS = {"smoke": {"games": 12, "maps": 1, "duels": 0, "judge": False},
         "check": {"games": 30, "maps": None, "duels": 0, "judge": True},
         "full": {"games": 120, "maps": None, "duels": 60, "judge": True}}
CODE_DIRS = ["rules", "ai", "data", "tools/autoplay"]
CACHE = os.path.join(ROOT, "balance-cache")
GODOTS = [os.environ.get("GODOT", ""), "/home/box/playtester/godot/godot", "/opt/godot/Godot_v4.5.1-stable_linux.x86_64", "godot"]


def sh(*args):
    return subprocess.run(args, cwd=ROOT, capture_output=True, text=True).stdout.strip()


def godot():
    for g in GODOTS:
        if g and (os.path.exists(g) or g == "godot"):
            return g


def code_key():
    """(hash of the committed game code, dirty?)"""
    dirty = bool(sh("git", "status", "--porcelain", "--", *CODE_DIRS))
    trees = sh("git", "rev-parse", *["HEAD:" + d for d in CODE_DIRS])
    return hashlib.sha1(trees.encode()).hexdigest()[:12], dirty


SLUG_MOST = 120


def rules_slug(rules):
    parts = sorted(p for p in rules.split() if p)
    # a folder's name on every machine: Windows can't check out a name with a colon in it (ASCENDANT_LIVELIHOODS=1:2:10...)
    slug = re.sub(r'[:*?"<>|/\\]', ".", "_".join(p.replace("ASCENDANT_", "").replace("=", "-").lower() for p in parts)) or "as-shipped"
    # and Windows stops at 260 characters for the whole path: a long set of rules keeps its start and a hash (the ledger has it whole)
    return slug if len(slug) <= SLUG_MOST else slug[:SLUG_MOST - 9] + "-" + hashlib.sha1(slug.encode()).hexdigest()[:8]


def have_map(map_id):
    return map_id in ("noonfork", DUEL_MAP) or map_id in GENERATED or os.path.exists(os.path.join(ROOT, "data", "maps", map_id + ".gd"))


def read_rows(path):
    if not os.path.exists(path):
        return []
    op = gzip.open if path.endswith(".gz") else open
    out = []
    with op(path, "rt") as f:
        for line in f:
            line = line.strip()
            if line.endswith("}"):
                try:
                    out.append(json.loads(line))
                except ValueError:
                    pass
    return out


def write_rows(path, rows):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with gzip.open(path, "wt") as f:
        for g in sorted(rows, key=lambda g: g["seed"]):
            f.write(json.dumps(g, separators=(",", ":")) + "\n")


def runs_of(seeds):
    """Contiguous runs [(first, last)] of a sorted seed list."""
    out = []
    for s in seeds:
        if out and s == out[-1][1] + 1:
            out[-1][1] = s
        else:
            out.append([s, s])
    return out


def broke(log):
    """The first script error in a game's log with its trace, or "". A script error stops Godot's run without ending it."""
    with open(log, errors="replace") as f:
        lines = f.read().split("\n")
    for i, line in enumerate(lines):
        if "SCRIPT ERROR" in line:
            return "\n".join(lines[max(0, i - 12):i + 8])
    return ""


def play(map_id, duel, seeds, env, jobs):
    """Plays `seeds` (game numbers, 1-based) in up to `jobs` processes; returns rows in seed order."""
    if not seeds:
        return []
    chunks = []
    per = max(1, math.ceil(len(seeds) / jobs))
    for first, last in runs_of(sorted(seeds)):
        k = first
        while k <= last:
            chunks.append((k, min(last, k + per - 1)))
            k += per
    tmp = tempfile.mkdtemp(prefix="balance-")
    procs = []
    running = []
    todo = list(enumerate(chunks))
    while todo or running:
        while todo and len(running) < jobs:
            i, (a, b) = todo.pop(0)
            out = os.path.join(tmp, "%d.jsonl" % i)
            cmd = [godot(), "--headless", "--path", ROOT, "-s", "tools/autoplay/pace_trace.gd", "--", "--games", str(b), "--seed", "1",
                   "--from", str(a - 1), "--to", str(b), "--jsonl", out]
            cmd += ["--duel", ",".join(duel)] if duel else ["--map", map_id]
            with open(out + ".log", "w") as log:
                p = subprocess.Popen(cmd, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT)
            p.log = out + ".log"
            running.append(p)
            procs.append(out)
        for p in running:
            why = broke(p.log)
            if why:
                for q in running:
                    q.kill()
                sys.exit("A game on %s broke, so the run stopped. Its log: %s\n%s" % (map_id or "the isle", p.log, why))
        running = [p for p in running if p.poll() is None]
        time.sleep(0.5)
    rows = []
    for out in procs:
        rows += read_rows(out)
    return sorted(rows, key=lambda g: g["seed"])


def wilson(k, n, z=1.96):
    if n == 0:
        return 0.0, 1.0
    p = k / n
    d = 1 + z * z / n
    c = (p + z * z / (2 * n)) / d
    h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return c - h, c + h


def verdict(k, n, band):
    """in band / out, could be luck / OUT (clearly): by the 95% interval of k of n."""
    lo, hi = wilson(k, n)
    share = k / n if n else 0.0
    if band[0] <= share <= band[1]:
        return "in"
    return "OUT" if hi < band[0] or lo > band[1] else "out?"


def measures(rows):
    n = len(rows)
    turns = sorted(g["turns"] for g in rows)
    decided = [pace_report.decided(g) for g in rows]
    rival, quiet = [], []
    for g in rows:
        r = g["rows"]
        rival.append(sum(v["rival"] for row in r for v in row.values()) / 2.0)
        last = r[(2 * len(r)) // 3:]
        quiet.append(sum(1 for row in last if all(v["rival"] == 0 and v["hold"] == 0 for v in row.values())) / max(1, len(last)))
    return {"games": n, "median": median(turns) if turns else 0, "cap": sum(1 for g in rows if not g["finished"]),
            "decided": median([d for d in decided if d]) if any(decided) else 0, "rival": median(rival) if rival else 0,
            "quiet": 100.0 * sum(quiet) / n if n else 0.0, "problems": sum(g["violations"] + g["errors"] for g in rows),
            "secs": sum(g.get("ms", 0) for g in rows) / 1000.0}


def line(label, rows, band=BAND3, factions=FACTIONS, judge=True):
    """The one report line."""
    m = measures(rows)
    n = m["games"]
    if n == 0:
        return "%-22s no games" % label
    shares = []
    for f in factions:
        k = sum(1 for g in rows if g["winner"] == f)
        played = sum(1 for g in rows if f in g["seats"])
        if played == 0:
            continue
        mark = {"in": "", "out?": " (out, could be luck)", "OUT": " (OUT)"}[verdict(k, played, band)] if judge else ""
        shares.append("%s %.0f%%%s" % (NAMES[f], 100.0 * k / played, mark))
    return "%-22s %3d games | %s | median %g turns, decided %g, %d at the cap | rival battles %g a game | quiet last-third turns %.0f%% | problems %d" % (
        label, n, ", ".join(shares), m["median"], m["decided"], m["cap"], m["rival"], m["quiet"], m["problems"])


def ending_line(rows):
    """How the last third went (12-23, docs/cloud-run-1223-ending.md), and the Ascensions where the game has them."""
    s = ledger.summarize(rows)
    lead = s.get("leader12") or {"games": 0, "wins": 0}
    out = "%-22s turn-12 leader wins %.0f%% | lead changes after turn 20 in %d | late turns with no battle between rivals %s%%" % (
        "", 100.0 * lead["wins"] / max(1, lead["games"]), s.get("lead_change_after_20") or 0, s.get("no_rival_last_third"))
    r = s.get("rites")
    if r:
        out += "\n%-22s Ascensions: in %d games, first turn %s, %d begun (%d by the land leader), %d broken %s, %d finished, rivals' assaults on the place %d (%d won), hosts beaten %d of %d" % (
            "", r["games"], r["first_turn"], r["began"], r["began_by_leader"], r["broken"], r["broken_by"] or "", r["done"], r["assaults"], r["assaults_won"], r["marches_beaten"], r["marches"])
    return out


def clearly_out(rows, band, factions):
    out = []
    for f in factions:
        played = sum(1 for g in rows if f in g["seats"])
        k = sum(1 for g in rows if g["winner"] == f)
        if played and verdict(k, played, band) == "OUT":
            out.append("%s %d of %d" % (NAMES[f], k, played))
    return out


def row_set(tier, map_id, duel, n, env, jobs, cache_dir, stop):
    """One row of the report: n games on a map (or n duels of a pair), from the cache where it has them. Returns (rows, note).
    Every row is written to the ledger (_record): once for a set of games on a code and conditions, again only if games were played."""
    rows, note, fresh = _row_set(tier, map_id, duel, n, env, jobs, cache_dir, stop)
    _record(tier, map_id, duel, rows, env, fresh, note)
    return rows, note


def _record(tier, map_id, duel, rows, env, fresh, note):
    if not rows or os.environ.get("BALANCE_LEDGER") == "off":
        return
    line = ledger.make_line(rows, DUEL_MAP if duel else map_id, env=ledger.ascendant_env(env), tier=tier,
                            label="%s v %s" % duel if duel else "", source="check", fresh=fresh,
                            stopped_early=note.startswith("STOPPED EARLY"), note=note if note.startswith("STOPPED EARLY") else "")
    ledger.append(line, os.environ.get("BALANCE_LEDGER") or None)


def _row_set(tier, map_id, duel, n, env, jobs, cache_dir, stop):
    name = "%s-%s" % duel if duel else map_id
    path = os.path.join(cache_dir, name + ".jsonl.gz") if cache_dir else ""
    cached = {g["seed"]: g for g in read_rows(path)} if path else {}
    want = list(range(1, n + 1))
    have = {s: cached[s] for s in want if s in cached}
    note = "%d from the cache" % len(have) if have else ""
    band, factions = (BAND2, [duel[0]]) if duel else (BAND3, FACTIONS)
    played = 0
    phases = [want[:max(1, n // 3)], want[max(1, n // 3):]] if stop and TIERS[tier]["judge"] and n >= 30 else [want]
    for i, phase in enumerate(phases):
        missing = [s for s in phase if s not in have]
        fresh = play(map_id, duel, missing, env, jobs)
        played += len(fresh)
        for g in fresh:
            have[g["seed"]] = g
        if path and fresh:
            cached.update(have)
            write_rows(path, cached.values())
        got = [have[s] for s in want if s in have]
        if duel:
            got_judged = [g for g in got if g["winner"]]
        else:
            got_judged = got
        if i == 0 and len(phases) > 1:
            bad = clearly_out(got_judged, band, factions)
            if bad:
                return got, "STOPPED EARLY after %d of %d: %s is clearly out of band" % (len(got), n, "; ".join(bad)), played
    return [have[s] for s in want if s in have], note, played


def run(tier, rules, label, jobs, maps, stop, use_cache, games=0):
    t0 = time.time()
    spec = dict(TIERS[tier], games=games or TIERS[tier]["games"])
    env = dict(os.environ)
    for part in rules.split():
        k, _, v = part.partition("=")
        env[k] = v
    env.setdefault("ASCENDANT_PACE", "standard")  # PaceData.DEFAULT: the bench plays the game as a new game starts
    rules_all = " ".join(sorted(set(rules.split()) | ({"ASCENDANT_PACE=" + env["ASCENDANT_PACE"]} if "ASCENDANT_PACE=" not in rules else set())))
    code, dirty = code_key()
    cache_dir = os.path.join(CACHE, code, rules_slug(rules_all)) if use_cache and not dirty else ""
    print("# balance %s: %s" % (tier, label or rules_slug(rules_all)))
    print("code %s%s, rules: %s, %d processes" % (code, " + UNCOMMITTED CHANGES (nothing cached)" if dirty else "", rules_all, jobs))
    wanted = [m for m in (maps or MAPS)]
    present = [m for m in wanted if have_map(m)]
    for m in wanted:
        if m not in present:
            print("skipped: map '%s' is not in this tree" % m)
    if spec["maps"]:
        present = present[:spec["maps"]]
    pooled, ok, secs = [], True, {}
    for m in present:
        rows, note = row_set(tier, m, None, spec["games"], env, jobs, cache_dir, stop)
        pooled += rows
        secs[m] = measures(rows)["secs"] / max(1, len(rows))
        print(line(m, rows, judge=spec["judge"]) + ("   [%s]" % note if note else ""))
        print(ending_line(rows))
    if len(present) > 1:
        print(line("pooled (%d maps)" % len(present), pooled, judge=spec["judge"]))
    duels = []
    for pair in PAIRS if spec["duels"] else []:
        rows, note = row_set(tier, DUEL_MAP, pair, spec["duels"], env, jobs, cache_dir, stop)
        duels += rows
        decisive = [g for g in rows if g["winner"]]
        k = sum(1 for g in decisive if g["winner"] == pair[0])
        v = verdict(k, len(decisive), BAND2) if decisive else "in"
        print("%-22s %3d duels | %s wins %.0f%% of %d decisive%s | median %g turns, %d unfinished | problems %d%s" % (
            "%s v %s" % (NAMES[pair[0]], NAMES[pair[1]]), len(rows), NAMES[pair[0]], 100.0 * k / max(1, len(decisive)), len(decisive),
            {"in": "", "out?": " (out, could be luck)", "OUT": " (OUT)"}[v], median([g["turns"] for g in rows]) if rows else 0,
            sum(1 for g in rows if not g["finished"]), sum(g["violations"] + g["errors"] for g in rows), "   [%s]" % note if note else ""))
    everything = pooled + duels
    problems = sum(g["violations"] + g["errors"] for g in everything)
    unfinished = sum(1 for g in pooled if not g["finished"])
    if tier == "smoke":
        ok = problems == 0 and unfinished <= 1 and len(pooled) == spec["games"]
        print("SMOKE %s: %d problems, %d of %d games at the turn cap" % ("passes" if ok else "FAILS", problems, unfinished, len(pooled)))
    cpu = sum(g.get("ms", 0) for g in everything) / 60000.0
    print("cost: %.1f minutes on the clock now; the games took %.1f process-minutes when they were played (%s)" % (
        (time.time() - t0) / 60.0, cpu, ", ".join("%s %.0f s a game" % kv for kv in secs.items()) or "all from the cache"))
    return 0 if ok and problems == 0 else 1


def cost():
    by_map = {}
    for base, _dirs, files in os.walk(CACHE):
        for f in files:
            if f.endswith(".jsonl.gz"):
                for g in read_rows(os.path.join(base, f)):
                    by_map.setdefault(f[:-9], []).append(g)
    for name, rows in sorted(by_map.items()):
        ms = [g["ms"] / 1000.0 for g in rows if g.get("ms")]
        t = [g["turns"] for g in rows]
        print("%-22s %4d games | %.0f s a game (median %.0f) | median %g turns | %.2f s a game turn" % (
            name, len(rows), sum(ms) / len(ms), median(ms), median(t), sum(ms) / max(1, sum(t))))


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if argv[0] == "cost":
        cost()
        return 0
    if argv[0] == "report":
        rows = []
        for f in argv[2:]:
            rows += read_rows(f)
        print(line(argv[1], rows))
        return 0
    tier = argv[0]
    if tier not in TIERS:
        print(__doc__)
        return 2
    opt = {"--rules": "", "--label": "", "--jobs": str(os.cpu_count() or 4), "--maps": "", "--games": ""}
    flags = set()
    i = 1
    while i < len(argv):
        if argv[i] in opt:
            opt[argv[i]] = argv[i + 1]
            i += 2
        else:
            flags.add(argv[i])
            i += 1
    return run(tier, opt["--rules"], opt["--label"], int(opt["--jobs"]), [m for m in opt["--maps"].split(",") if m],
               "--no-stop" not in flags, "--no-cache" not in flags, int(opt["--games"] or 0))


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
