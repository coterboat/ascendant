#!/usr/bin/env python3
"""Prices the deeds of deed_trace.gd's games (docs/design-notes/tech-trees-1222.md "Two tracks?") and says when each faction
would reach its Oath, Becoming and Height.
  python3 tools/autoplay/deed_report.py LABEL trace.jsonl [...] > report.md
The weights and prices are the table at the top of this file: change them and run again. A step is taken the turn its price is
there (the research side of its needs is not modelled). The Crown's Fealty is banked; the Clans' Glory burns by 1 on a turn
without a battle; the Candlewake's Remembrance is a level: the Wake as it stands plus what its deeds have left, never spent."""
import json
import statistics as st
import sys

NAMES = {"kingdom": "Crown (Fealty, banked)", "beasts": "Clans (Glory, burns)", "candlewake": "Candlewake (Remembrance, a tide)"}
PRICES = {"kingdom": [10, 25, 40], "beasts": [10, 25, 40], "candlewake": [10, 25, 40]}
STEPS = ["Oath", "Becoming", "Height"]
FLOOR_EVERY = 2  # 1 for every this many turns while the capital is held; 0 for no floor


def gain(fid, r, t, floor):
    g = 0
    if fid == "kingdom":
        g = 2 * r["held3"] + 3 * r["pal"] + 4 * r["keep"] + 2 * r["home"]
    elif fid == "beasts":
        g = 3 * r["rival"] + (r["hold"] if t <= 10 else 0) + r["took"] + r["tempo"] + 5 * r["sack"]
    else:
        g = 2 * r["hot"] + min(2, r["risen"])
    if floor and r["cap"] and t % FLOOR_EVERY == 0:
        g += 1
    return g


def walk(fid, rows, floor=True):
    """The turn each step is reached ([oath, becoming, height], None where never) and what was earned in all."""
    bank, earned, out, step = 0, 0, [None, None, None], 0
    for t, r in enumerate(rows, start=1):
        if fid == "beasts" and not r["fought"]:
            bank = max(0, bank - 1)
        g = gain(fid, r, t, floor)
        bank += g
        earned += g
        level = bank + (2 * r["wl"] + 5 * r["dw"] if fid == "candlewake" else 0)
        while step < 3:
            if fid == "candlewake":
                if level < sum(PRICES[fid][: step + 1]):
                    break
            else:
                if bank < PRICES[fid][step]:
                    break
                bank -= PRICES[fid][step]
            out[step] = t
            step += 1
    return out, earned


def med(xs):
    xs = [x for x in xs if x is not None]
    return st.median(xs) if xs else None


def main():
    label = sys.argv[1]
    games = []
    for path in sys.argv[2:]:
        games += [json.loads(l) for l in open(path) if l.strip()]
    n = len(games)
    turns = [g["turns"] for g in games]
    out = [f"# {label}: the deeds of {n} games of three, pace {games[0]['pace']}", "",
           f"Median length {st.median(turns)} turns. Steps cost {PRICES['kingdom']} (the Candlewake's are levels: {[sum(PRICES['candlewake'][:i + 1]) for i in range(3)]}).", ""]
    for floor in (True, False):
        out += [f"## {'With' if floor else 'Without'} the floor (1 every {FLOOR_EVERY} turns while the capital is held)", "",
                "| | earned by turn 10 / 20 / 30 (median) | Oath: turn (reached in) | Becoming | Height | today's Oath / transformation |", "|---|---|---|---|---|---|"]
        for fid in NAMES:
            reach = [[], [], []]
            by = {10: [], 20: [], 30: []}
            today = [[], []]
            seats = 0
            for g in games:
                rows = g["factions"][fid]
                seats += 1
                steps, _ = walk(fid, rows, floor)
                for i in range(3):
                    reach[i].append(steps[i])
                for t in by:
                    if len(rows) >= t:
                        by[t].append(walk(fid, rows[:t], floor)[1])
                for i, key in enumerate(("oath", "trans")):
                    today[i].append(next((t for t, r in enumerate(rows, start=1) if r[key] > 0), None))
            cells = [f"{med(reach[i])} ({100 * sum(x is not None for x in reach[i]) // seats}%)" for i in range(3)]
            out.append(f"| {NAMES[fid]} | {' / '.join(str(med(by[t])) for t in by)} | {cells[0]} | {cells[1]} | {cells[2]} | {med(today[0])} / {med(today[1])} |")
        out.append("")
        # the leader problem: one side clearly ahead on land at turn 12
        lead, rest, gap = [], [], []
        for g in games:
            if g["turns"] < 12:
                continue
            land = {f: g["factions"][f][11]["land"] for f in g["factions"]}
            top = max(land, key=land.get)
            if land[top] < max(v for f, v in land.items() if f != top) + 2:
                continue
            tb = walk(top, g["factions"][top], floor)[0][1]
            others = [walk(f, g["factions"][f], floor)[0][1] for f in g["factions"] if f != top]
            lead.append(tb)
            rest += others
            if tb is not None and all(o is not None for o in others):
                gap.append(st.mean(others) - tb)
        out.append(f"The leader problem: in {len(lead)} games one side led by 2 or more provinces at turn 12. Its Becoming: median turn {med(lead)} "
                   f"(reached in {100 * sum(x is not None for x in lead) // max(1, len(lead))}%). The other two: turn {med(rest)} "
                   f"(reached in {100 * sum(x is not None for x in rest) // max(1, len(rest))}%). Where all three reach it, the leader is {st.mean(gap) if gap else 0:.1f} turns sooner on average ({len(gap)} games).")
        out.append("")
    out += ["## What the deeds are made of (a seat, a game, mean)", "", "| | " + " | ".join(["took", "tempo", "held3", "pal", "keep", "home", "rival", "hold", "sack", "quiet turns", "hot", "risen", "Wake-Line / Deep Wake at the end"]) + " |", "|" + "---|" * 14]
    for fid in NAMES:
        rows = [g["factions"][fid] for g in games]
        def m(k):
            return f"{st.mean(sum(r[k] for r in rs) for rs in rows):.1f}"
        quiet = f"{st.mean(sum(1 - r['fought'] for r in rs) for rs in rows):.1f}"
        out.append(f"| {NAMES[fid].split(' (')[0]} | " + " | ".join([m("took"), m("tempo"), m("held3"), m("pal"), m("keep"), m("home"), m("rival"), m("hold"), m("sack"), quiet, m("hot"), m("risen"),
                   f"{st.mean(rs[-1]['wl'] for rs in rows):.1f} / {st.mean(rs[-1]['dw'] for rs in rows):.1f}"]) + " |")
    print("\n".join(out))


if __name__ == "__main__":
    main()
