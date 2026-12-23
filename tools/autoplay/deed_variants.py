#!/usr/bin/env python3
"""The guards on the deed track, compared on deed_trace.gd's recorded games (docs/design-notes/tech-trees-1222.md "Two tracks?").
  python3 tools/autoplay/deed_variants.py trace.jsonl [...] > variants.md
Each row is one set of rules; the columns are the turn of each faction's Oath and Becoming (median, and the share of seats that
reach it) and the leader problem: where one side leads by 2 or more provinces at turn 12, how much sooner it reaches its Becoming."""
import json
import statistics as st
import sys

F = ["kingdom", "beasts", "candlewake"]


def gain(fid, r, t, c, behind):
    if fid == "kingdom":
        g = 2 * r["held3"] + 3 * r["pal"] + 4 * r["keep"] + 2 * r["home"]
    elif fid == "beasts":
        g = 3 * r["rival"] + (r["hold"] if t <= 10 else 0) + r["took"] + (r["tempo"] if c.get("tempo", True) else 0) + 5 * r["sack"]
    else:
        g = 2 * r["hot"] + min(c.get("risen_cap", 2), r["risen"])
    if behind and c.get("behind_double"):
        g *= 2
    if c.get("turn_cap"):
        g = min(g, c["turn_cap"])
    if c.get("floor") and r["cap"] and t % c["floor"] == 0:
        g += 1
    return g


def walk(fid, game, c):
    rows = game["factions"][fid]
    prices = c["prices"][fid]
    bank, out, step = 0, [None, None, None], 0
    for t, r in enumerate(rows, start=1):
        others = [game["factions"][o][t - 1]["land"] for o in game["factions"] if o != fid and len(game["factions"][o]) >= t]
        behind = bool(others) and r["land"] < max(others)
        if fid == "beasts" and c.get("burn") and not r["fought"]:
            bank = max(0, bank - 1)
        bank += gain(fid, r, t, c, behind)
        if fid == "beasts" and c.get("no_hoard") and step < 3:
            bank = min(bank, prices[step])
        level = bank
        if fid == "candlewake":
            dw = r["dw"] - (1 if c.get("no_capital") and r["cap"] else 0)
            level += c.get("wl", 2) * r["wl"] + c.get("dw", 5) * max(0, dw)
        while step < 3:
            if fid == "candlewake":
                if level < sum(prices[: step + 1]):
                    break
            else:
                # "land_price": each province held above the even share (a third of the map) adds this to the step's price
                price = prices[step] + c.get("land_price", 0) * max(0, r["land"] - 6)
                if bank < price:
                    break
                bank -= price
            out[step] = t
            step += 1
    return out


def med(xs):
    xs = [x for x in xs if x is not None]
    return st.median(xs) if xs else None


def cell(xs):
    return f"{med(xs)} ({100 * sum(x is not None for x in xs) // len(xs)}%)"


def row(name, games, c):
    cells = []
    for fid in F:
        steps = [walk(fid, g, c) for g in games]
        cells.append(f"{cell([s[0] for s in steps])} / {cell([s[1] for s in steps])}")
    lead, rest, gaps = [], [], []
    for g in games:
        if g["turns"] < 12:
            continue
        land = {f: g["factions"][f][11]["land"] for f in F}
        top = max(land, key=land.get)
        if land[top] < max(v for f, v in land.items() if f != top) + 2:
            continue
        tb = walk(top, g, c)[1]
        others = [walk(f, g, c)[1] for f in F if f != top]
        lead.append(tb)
        rest += others
        # a side that never reaches it is counted as reaching it at the game's end, so the gap does not hide the worst cases
        gaps.append(st.mean((o if o is not None else g["turns"]) for o in others) - (tb if tb is not None else g["turns"]))
    return f"| {name} | {cells[0]} | {cells[1]} | {cells[2]} | {med(lead)} ({100 * sum(x is not None for x in lead) // len(lead)}%) | {med(rest)} ({100 * sum(x is not None for x in rest) // len(rest)}%) | {st.mean(gaps):.1f} |"


def main():
    games = []
    for path in sys.argv[1:]:
        games += [json.loads(l) for l in open(path) if l.strip()]
    base = {"prices": {f: [10, 25, 40] for f in F}, "floor": 2, "burn": True}
    tuned = {"prices": {"kingdom": [10, 14, 30], "beasts": [8, 14, 30], "candlewake": [10, 14, 30]}, "floor": 2, "no_hoard": True,
             "no_capital": True, "risen_cap": 1, "wl": 1, "dw": 3}
    rows = [("as proposed: 10/25/40, the Clans' burn, floor 1 in 2", base),
            ("the same without the burn", dict(base, burn=False)),
            ("tuned prices (Crown 10/14/30, Clans 8/14/30, Candlewake levels 10/24/54), no hoard for the Clans, a smaller tide", tuned),
            ("tuned + floor 1 in 4", dict(tuned, floor=4)),
            ("tuned + no floor", dict(tuned, floor=0)),
            ("tuned + at most 4 from deeds a turn", dict(tuned, turn_cap=4)),
            ("tuned + deeds pay double while behind on land", dict(tuned, behind_double=True)),
            ("tuned + cap 4 + double while behind", dict(tuned, turn_cap=4, behind_double=True)),
            ("tuned + each province above 6 adds 2 to a step's price", dict(tuned, land_price=2)),
            ("tuned + double while behind + land price 2", dict(tuned, behind_double=True, land_price=2)),
            ("AS BUILT NEXT: double while behind, no tempo for the Clans, Clans 6/10/30", dict(tuned, behind_double=True, tempo=False, prices=dict(tuned["prices"], beasts=[6, 10, 30]))),
            ("tuned + cap 4 + double while behind + floor 1 in 4", dict(tuned, turn_cap=4, behind_double=True, floor=4))]
    print(f"# The deed track's guards on {len(games)} recorded games\n")
    print("Oath / Becoming: median turn (share of seats that reach it). Leader: games where one side leads by 2 or more provinces at turn 12; the gap counts a side that never reaches its Becoming as reaching it at the game's end.\n")
    print("| rules | Crown: Oath / Becoming | Clans | Candlewake | the leader's Becoming | the other two | gap in turns |\n|---|---|---|---|---|---|---|")
    for name, c in rows:
        print(row(name, games, c))


if __name__ == "__main__":
    main()
