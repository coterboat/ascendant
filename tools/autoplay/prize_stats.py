#!/usr/bin/env python3
"""12-22 (docs/cloud-run-1222-neutrals.md): when the prize provinces fell, from bench rows.
  prize_stats.py FILE...     three_way.gd's .jsonl rows and pairs.gd's saved .json results, mixed
Prints one markdown row per group (the map and neutrals of a .jsonl, the cell of a pairs file): games, who won, median length,
the turn the first Noonwatch was broken (median, earliest), games where it was by turn 8, games where none fell, how often a
prize changed hands afterwards, and garrisons that mended after a failed attack."""
import json, re, sys, statistics, collections

def rows_of(path):
    text = open(path).read()
    if path.endswith(".jsonl"):
        return [("3w", json.loads(l)) for l in text.splitlines() if l.strip().startswith("{")]
    text = re.sub(r"(?m)^(-?\d+):", r'"\1":', text)  # pairs.gd saves with var_to_str: a number may be a key
    data = json.loads(text)
    rows = data.get("results", data) if isinstance(data, dict) else data
    return [("pair", r) for r in rows if isinstance(r, dict)]

groups = collections.OrderedDict()
for path in sys.argv[1:]:
    for kind, r in rows_of(path):
        key = "%s %s" % (r.get("map", "noonfork"), r.get("neutrals") or "classic") if kind == "3w" else "duel %s" % r.get("cell", "?")
        groups.setdefault(key, []).append(r)
print("| games | n | wins | median length | first Noonmark: median (earliest) | by turn 8 | never | changed hands | mended |")
print("|---|---|---|---|---|---|---|---|---|")
for key, rows in groups.items():
    done = [r for r in rows if r.get("finished")]
    wins = collections.Counter(r.get("winner") or "draw" for r in done)
    firsts, early, never, swaps, mended = [], 0, 0, 0, 0
    for r in rows:
        guards = [p for p in r.get("prizes", []) if p.get("guard")]
        swaps += len(r.get("prizes", [])) - len(guards)
        mended += int(r.get("mended", 0))
        if not guards:
            never += 1
            continue
        firsts.append(int(guards[0]["turn"]))
        early += 1 if firsts[-1] <= 8 else 0
    win_text = ", ".join("%s %d (%.0f%%)" % (f, n, 100.0 * n / max(1, len(rows))) for f, n in sorted(wins.items()))
    first_text = "%g (%d)" % (statistics.median(firsts), min(firsts)) if firsts else "-"
    print("| %s | %d | %s | %s | %s | %d | %d | %d | %d |" % (key, len(rows), win_text,
        "%g" % statistics.median([int(r["turns"]) for r in done]) if done else "-", first_text, early, never, swaps, mended))
