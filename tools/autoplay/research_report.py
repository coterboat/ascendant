#!/usr/bin/env python3
"""What research a game buys: the tables of docs/cloud-run-1222-techtree.md, from research_trace.gd's lines.
  python3 tools/autoplay/research_report.py LABEL trace_a.jsonl [trace_b.jsonl ...] > report.md
Per faction: win share, the share of its tree a seat and a winner hold at the end (by nodes' price and by count), the research
gained, how many distinct identity paths were taken, the battles a game, and for every node how often it was taken and when."""
import collections
import json
import statistics as st
import sys

NAMES = {"kingdom": "Crown", "beasts": "Clans", "candlewake": "Candlewake"}


def node_steps():
    """{node id: "oath" | "becoming" | "height"} for the deep trees (data/deep_paths.gd) and for today's Oaths and transformations."""
    import os
    import re
    out = {}
    here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
    for m in re.finditer(r'"id": "(d_\w+)", "name": "[^"]+", "step": "(\w+)"', open(os.path.join(here, "deep_paths.gd")).read()):
        if m.group(2) in ("oath", "becoming", "height"):
            out[m.group(1)] = m.group(2)
    for m in re.finditer(r'"id": "(\w+)", "name": "[^"]+", "kind": "(oath|transformation)"', open(os.path.join(here, "paths.gd")).read()):
        out.setdefault(m.group(1), "oath" if m.group(2) == "oath" else "becoming")
    return out


def med(xs):
    return st.median(xs) if xs else 0


def main():
    label = sys.argv[1]
    games = []
    for path in sys.argv[2:]:
        with open(path) as f:
            games += [json.loads(line) for line in f if line.strip()]
    games.sort(key=lambda g: g["seed"])
    n = len(games)
    wins = collections.Counter(g["winner"] for g in games if g["winner"])
    turns = [g["turns"] for g in games]
    out = [f"# {label}: {n} games of three, pace {games[0]['pace']}, {'deep' if games[0].get('deep') else 'today'}'s tree", ""]
    out.append(f"- Length: median {med(turns)} turns; quartiles {st.quantiles(turns, n=4)[0]:.0f} / {st.quantiles(turns, n=4)[2]:.0f}; "
               f"over 40 turns: {sum(t > 40 for t in turns)}; at the cap: {sum(not g['finished'] for g in games)}.")
    out.append(f"- Problems: {sum(g['violations'] for g in games)} violations, {sum(g['errors'] for g in games)} errors"
               + (f" (first: {next(g['first_problem'] for g in games if g['first_problem'])})" if any(g['first_problem'] for g in games) else "") + ".")
    out += ["", "| | wins | tree (list price) | winner: spent / share of tree / nodes | every seat: spent / share / nodes | research gained (winner / seat) | paths taken | battles a game (rivals / Free Holds) |",
            "|---|---|---|---|---|---|---|---|"]
    path_notes = []
    per_node = collections.defaultdict(lambda: collections.defaultdict(list))
    orders = collections.defaultdict(collections.Counter)
    for fid in NAMES:
        rows = [(g, g["factions"][fid]) for g in games if fid in g["factions"]]
        won = [(g, r) for g, r in rows if g["winner"] == fid]
        tree = med([r["tree"] for _, r in rows])

        def cell(sel):
            if not sel:
                return "none"
            # "own_nodes": the nodes it bought (on a deep tree, without today's nodes that came with them)
            return f"{med([r['spent'] for _, r in sel]):.0f} / {100 * med([r['spent'] / max(1, r['tree']) for _, r in sel]):.0f}% / {med([r.get('own_nodes', len(r['nodes'])) for _, r in sel]):.0f}"
        paths = collections.Counter(r["path"] or "(none)" for _, r in rows)
        won_paths = collections.Counter(r["path"] or "(none)" for _, r in won)
        path_notes.append(f"- {NAMES[fid]}, wins by path: " + ", ".join(f"{k} {won_paths[k]} of {v}" for k, v in paths.most_common()))
        out.append(f"| {NAMES[fid]} | {wins[fid]} ({100 * wins[fid] / n:.1f}%) | {tree:.0f} | {cell(won)} | {cell(rows)} | "
                   f"{med([r['gained'] for _, r in won]):.0f} / {med([r['gained'] for _, r in rows]):.0f} | "
                   f"{', '.join(f'{k} {v}' for k, v in paths.most_common())} | "
                   f"{st.mean([r['rival'] for _, r in rows]):.1f} / {st.mean([r['hold'] for _, r in rows]):.1f} |")
        for g, r in rows:
            for i, (nid, turn) in enumerate(r["nodes"]):
                per_node[fid][nid].append((i + 1, turn))
            orders[fid][" > ".join(nid for nid, _ in r["nodes"][:4])] += 1
    out += [""] + path_notes
    out += ["", "## When the Oath, the Becoming and the Height land (median turn; share of seats)", "", "| | Oath | Becoming | Height | quiet turns a game (no battle) |", "|---|---|---|---|---|"]
    steps = node_steps()
    for fid in NAMES:
        rows = [g["factions"][fid] for g in games if fid in g["factions"]]
        cells = []
        for want in ("oath", "becoming", "height"):
            ts = [next((t for nid, t in r["nodes"] if steps.get(nid) == want), None) for r in rows]
            got = [t for t in ts if t is not None]
            cells.append(f"{med(got):.0f} ({100 * len(got) // len(rows)}%)" if got else "none")
        quiet = [r["quiet"] for r in rows if "quiet" in r]
        out.append(f"| {NAMES[fid]} | {cells[0]} | {cells[1]} | {cells[2]} | {st.mean(quiet):.1f} |" if quiet else f"| {NAMES[fid]} | {cells[0]} | {cells[1]} | {cells[2]} | not recorded |")
    lead, rest, gaps = [], [], []
    for g in games:
        if g["turns"] < 12:
            continue
        land = {f: g["factions"][f]["land"][11] for f in g["factions"]}
        top = max(land, key=land.get)
        if land[top] < max(v for f, v in land.items() if f != top) + 2:
            continue
        def becoming(f):
            return next((t for nid, t in g["factions"][f]["nodes"] if steps.get(nid) == "becoming"), None)
        tb = becoming(top)
        others = [becoming(f) for f in g["factions"] if f != top]
        lead.append(tb)
        rest += others
        gaps.append(st.mean((o if o is not None else g["turns"]) for o in others) - (tb if tb is not None else g["turns"]))
    if lead:
        got = [x for x in lead if x is not None]
        got2 = [x for x in rest if x is not None]
        out += ["", f"The leader: in {len(lead)} games one side led by 2 or more provinces at turn 12. Its Becoming: median turn {med(got)} (reached in {100 * len(got) // len(lead)}%). "
                f"The other two: turn {med(got2)} (reached in {100 * len(got2) // len(rest)}%). Gap {st.mean(gaps):.1f} turns (a side that never reaches it counted at the game's end)."]
    out += ["", "## Research a turn (winner, median)", "", "| turn | rate | gained so far |", "|---|---|---|"]
    for t in (1, 5, 10, 15, 20, 25, 30, 35, 40):
        rates, sums = [], []
        for g in games:
            if g["winner"] and len(g["factions"][g["winner"]]["rate"]) >= t:
                r = g["factions"][g["winner"]]["rate"]
                rates.append(r[t - 1])
                sums.append(sum(r[:t]))
        if rates:
            out.append(f"| {t} ({len(rates)} games) | {med(rates):.0f} | {med(sums):.0f} |")
    for fid in NAMES:
        seats = sum(1 for g in games if fid in g["factions"])
        out += ["", f"## {NAMES[fid]}: every node, how often and when ({seats} seats)", "",
                "| node | taken | median place in the order | median turn |", "|---|---|---|---|"]
        for nid, xs in sorted(per_node[fid].items(), key=lambda kv: med([x[0] for x in kv[1]])):
            out.append(f"| {nid} | {100 * len(xs) / seats:.0f}% | {med([x[0] for x in xs]):.0f} | {med([x[1] for x in xs]):.0f} |")
        out += ["", f"First four picks, the commonest orders ({len(orders[fid])} distinct):", ""]
        for k, v in orders[fid].most_common(5):
            out.append(f"- {v}: {k}")
    print("\n".join(out))


if __name__ == "__main__":
    main()
