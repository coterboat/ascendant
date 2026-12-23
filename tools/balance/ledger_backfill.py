#!/usr/bin/env python3
"""Backfills the balance ledger from the game rows the lanes filed before it existed (12-22 and 12-23).

   python3 tools/balance/ledger_backfill.py BRANCH [BRANCH ...]      e.g. origin/claude/ascendant-pace-1222

Reads every .jsonl and .jsonl.gz under docs/bench-1222/ and balance-cache/ on each branch, straight from git. A file is one line
of the ledger; the same file on several branches (the lanes merge each other) is taken once, from the first branch given that
has it. What is recorded as a condition is only what is certain: what the game rows themselves say (a "pace", "map",
"neutrals", "curve" key that is the same in every row), and for balance-cache/<code>/<rules>/ the code key and the switches
its folder is named after. Everything else is "unknown"; the folder's own name is kept as `origin.path`, where the lane's log
explains it. A file that is not rows of games with a seat list and a winner is skipped and listed."""
import gzip, json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ledger


# The pace lane's own folders under docs/bench-1222/pace/, with the switches its log (docs/cloud-run-1222-pace.md) states for each.
# A folder not listed (tried/, strong-seat/, income-parts/) keeps "unknown".
PACE_FOLDERS = {
    "quick": {"ASCENDANT_PACE": "quick"}, "standard": {"ASCENDANT_PACE": "standard"}, "long": {"ASCENDANT_PACE": "long"},
    "standard-clans-tithes": {"ASCENDANT_PACE": "standard", "ASCENDANT_BUILDS": "tithes"},
    "standard-highnoon-varied-clans-tithes": {"ASCENDANT_PACE": "standard", "ASCENDANT_BUILDS": "tithes", "ASCENDANT_NEUTRALS": "varied", "ASCENDANT_MAP3": "highnoon"},
    "quick-highnoon-varied": {"ASCENDANT_PACE": "quick", "ASCENDANT_NEUTRALS": "varied", "ASCENDANT_MAP3": "highnoon"},
    "play-branch-check": {"ASCENDANT_PACE": "standard", "ASCENDANT_OFFICERS": "1"},
    "play-branch-120": {"ASCENDANT_PACE": "standard", "ASCENDANT_OFFICERS": "1"},
    "play-branch-duels": {"ASCENDANT_PACE": "standard", "ASCENDANT_OFFICERS": "1"},
}


def git(*args, raw=False):
    r = subprocess.run(("git",) + args, cwd=ledger.ROOT, capture_output=True)
    return r.stdout if raw else r.stdout.decode().strip()


def rows_of(ref, path):
    data = git("show", "%s:%s" % (ref, path), raw=True)
    if path.endswith(".gz"):
        data = gzip.decompress(data)
    out = []
    for line in data.decode("utf8", "replace").splitlines():
        line = line.strip()
        if line.startswith("{") and line.endswith("}"):
            try:
                out.append(json.loads(line))
            except ValueError:
                pass
    return out


def slug_env(slug):
    """The switches a balance-cache folder is named after ("officers-1_pace-standard"): check.py's rules_slug, read back."""
    if slug == "as-shipped":
        return {}
    env = {}
    for part in slug.split("_"):
        k, _, v = part.partition("-")
        env["ASCENDANT_" + k.upper()] = v
    return env


def main(refs):
    seen, added, skipped = set(), 0, []
    for ref in refs:
        listing = git("ls-tree", "-r", ref, "--", "docs/bench-1222", "balance-cache").splitlines()
        for entry in listing:
            meta, path = entry.split("\t", 1)
            blob = meta.split()[2]
            if not path.endswith((".jsonl", ".jsonl.gz")) or blob in seen:
                continue
            seen.add(blob)
            games = [g for g in rows_of(ref, path) if isinstance(g.get("seats"), list) and "winner" in g]
            if not games:
                skipped.append("%s:%s" % (ref, path))
                continue
            when = git("log", "-1", "--format=%cI", ref, "--", path) or ledger.UNKNOWN
            head = {g.get("head") for g in games if g.get("head")}
            code = {"commit": head.pop() if len(head) == 1 else ledger.UNKNOWN, "code": ledger.UNKNOWN, "data_version": ledger.UNKNOWN,
                    "branch": ref.replace("origin/", ""), "dirty": ledger.UNKNOWN}
            env, tier = ledger.UNKNOWN, ledger.UNKNOWN
            parts = path.split("/")
            if parts[0] == "balance-cache" and len(parts) == 4:
                code["code"] = parts[1]
                env = slug_env(parts[2])
                tier = "check"
            cond = ledger.row_conditions(games)
            map_id = str(cond.get("map", ledger.UNKNOWN))
            if parts[0] == "balance-cache":
                name = parts[-1].split(".")[0]
                map_id = "isle" if "-" in name else name
            note = ""
            three = all(len(g["seats"]) == 3 for g in games)
            if map_id == ledger.UNKNOWN and three and all("race" in g for g in games):
                # three_way.gd's rows: until the neutrals lane gave it ASCENDANT_MAP3 (and a "map" key in every row) its only map
                # was Noonfork, a constant of the tool
                map_id, note = "noonfork", "map from the tool: three_way.gd played only Noonfork when its rows carried no map"
            if map_id == ledger.UNKNOWN and parts[:3] == ["docs", "bench-1222", "pace"]:
                # the pace lane's own rows (docs/cloud-run-1222-pace.md): pace_trace.gd before it stamped the map
                map_id = "highnoon" if "highnoon" in path else ("noonfork" if three else "isle")
                note = "map from the pace lane's log"
            if parts[:3] == ["docs", "bench-1222", "pace"] and len(parts) > 4 and PACE_FOLDERS.get(parts[3]) is not None:
                env = dict(PACE_FOLDERS[parts[3]])  # the switches the pace lane's log states for its own folders
                note = "map and switches from the pace lane's log"
            if parts[:4] == ["docs", "bench-1222", "pace", "big-map"] and parts[-1].startswith("highnoon_"):
                env = slug_env(parts[-1][len("highnoon_"):].split(".")[0])  # filed under check.py's own folder name
            line = ledger.make_line(games, map_id, env=env, tier=tier, source="backfill", code=code, when=when, note=note,
                                    origin={"ref": ref, "path": path, "folder": "/".join(parts[2:-1]) if parts[0] == "docs" else "/".join(parts[:-1]),
                                            "when_is": "the commit that last touched the file"})
            if ledger.append(line, os.environ.get("BALANCE_LEDGER") or None):
                added += 1
    print("backfill: %d lines added from %d files; %d files skipped (not rows of games with seats and a winner)" % (added, len(seen), len(skipped)))
    for s in skipped:
        print("  skipped", s)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
