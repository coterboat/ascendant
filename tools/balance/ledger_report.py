#!/usr/bin/env python3
"""Reads the balance ledger (balance-ledger/ledger.jsonl): win rate by faction, by any condition, with the games and the 95%
range beside every number.

   python3 tools/balance/ledger_report.py                       by map
   python3 tools/balance/ledger_report.py --by day|map|players|branch|tier|code|pace|officers|neutrals|ASCENDANT_UPKEEP|...
   python3 tools/balance/ledger_report.py --by map --where players=3 --where pace=standard
   python3 tools/balance/ledger_report.py csv > ledger.csv      every line flattened, for a spreadsheet

--by and --where take a top-level field of a line (map, branch, tier, code, commit, source), "day" (the date it ran),
"players", a condition (pace, officers, ...) or an ASCENDANT_ switch. A line that does not record the field counts under
"unknown" (or "-" for a switch that was not set). The same set of games filed twice is counted once."""
import csv, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ledger

NAMES = {"kingdom": "Crown", "beasts": "Clans", "candlewake": "Candlewake"}


def field(line, key):
    if key == "day":
        return str(line.get("when", ledger.UNKNOWN))[:10]
    if key == "players":
        return str(line.get("results", {}).get("players", ledger.UNKNOWN))
    if key.startswith("ASCENDANT_"):
        env = line.get("env")
        return ledger.UNKNOWN if not isinstance(env, dict) else str(env.get(key, "-"))
    if key in line and not isinstance(line[key], (dict, list)):
        return str(line[key])
    cond = line.get("conditions", {})
    if key in cond:
        return str(cond[key])
    return ledger.UNKNOWN if line.get("backfilled") else "-"


def unique(lines):
    """Each set of games once (games_hash): the earliest line that holds it, unless a later line's note starts with "corrects"
    (the ledger is append-only, so a wrong line is put right by a later one), in which case the latest such line."""
    by_hash = {}
    for line in sorted(lines, key=lambda l: str(l.get("when", ""))):
        h = line.get("games_hash")
        if h not in by_hash or str(line.get("note", "")).startswith("corrects"):
            by_hash[h] = line
    return sorted(by_hash.values(), key=lambda l: str(l.get("when", "")))


def table(lines, by="map", where=()):
    lines = unique(lines)
    for key, value in where:
        lines = [l for l in lines if field(l, key) == value]
    groups = {}
    for line in lines:
        groups.setdefault(field(line, by), []).append(line)
    out = ["| %s | rows | games | Crown | Clans | Candlewake | median turns | unfinished | problems |" % by, "|---|---|---|---|---|---|---|---|---|"]
    for name in sorted(groups):
        ls = groups[name]
        games = sum(l["results"]["games"] for l in ls)
        cells = []
        for f in ("kingdom", "beasts", "candlewake"):
            counted = [l for l in ls if l["results"]["wins"].get(f) is not None]  # a report whose share fits no one count is left out
            k = sum(l["results"]["wins"].get(f, 0) for l in counted)
            n = sum(l["results"]["played"].get(f, 0) for l in counted)
            if n == 0:
                cells.append("-")
                continue
            lo, hi = ledger.wilson(k, n)
            cells.append("%.0f%% of %d (%.0f-%.0f)" % (100.0 * k / n, n, 100 * lo, 100 * hi))
        turns = [(l["results"].get("median_turns") if l["results"].get("median_turns") is not None else l["results"].get("median_decisive_turns"),
                  l["results"]["games"]) for l in ls]
        turns = [(t, n) for t, n in turns if t is not None]
        med = "%.1f" % (sum(t * n for t, n in turns) / sum(n for _t, n in turns)) if turns else "-"
        unf = [l["results"]["unfinished"] for l in ls if l["results"].get("unfinished") is not None]
        prob = [l["results"]["problems"] for l in ls if l["results"].get("problems") is not None]
        out.append("| %s | %d | %d | %s | %s | %s | %s | %s | %s |" % (name, len(ls), games, cells[0], cells[1], cells[2], med,
                                                                     sum(unf) if unf else "-", sum(prob) if prob else "-"))
    out.append("")
    out.append("Shares are of the games that faction played, with the 95% range. \"median turns\" is the rows' medians weighted by their games (a duel report gives the median of its decisive games). In duels a share is of all games played, unfinished ones included.")
    return "\n".join(out)


def flatten(d, prefix=""):
    out = {}
    for k, v in d.items():
        if isinstance(v, dict):
            out.update(flatten(v, prefix + k + "."))
        else:
            out[prefix + k] = v
    return out


def to_csv(lines, stream):
    flat = [flatten(l) for l in lines]
    keys = sorted({k for f in flat for k in f})
    w = csv.DictWriter(stream, fieldnames=keys)
    w.writeheader()
    for f in flat:
        w.writerow(f)


def main(argv):
    lines = ledger.read_ledger(os.environ.get("BALANCE_LEDGER") or None)
    if argv and argv[0] == "csv":
        to_csv(lines, sys.stdout)
        return 0
    if argv and argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    by, where = "map", []
    i = 0
    while i < len(argv):
        if argv[i] == "--by":
            by = argv[i + 1]
        elif argv[i] == "--where":
            where.append(tuple(argv[i + 1].split("=", 1)))
        i += 2
    print(table(lines, by, where))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
