#!/usr/bin/env python3
"""Fits what each kind of fighter is worth from battles fought by army_worth.gd, and scores every way the game could measure an army.

    python3 tools/balance/army_worth.py battles*.jsonl

A measure is judged by the battles it never saw: how often the side it calls bigger wins, and its log loss (0.693 is a coin).
Every measure gets the same help: one number for how much a lead is worth, one for the defender's edge."""
import json, sys
import numpy as np

WEARS = [float(a[7:]) for a in sys.argv if a.startswith("--wear=")] or [0.35, 0.5, 0.65]      # powers of a wounded fighter's share of hit points to try
ATT, DEF, HP, FULL, MOR, COST, LED = 1, 2, 3, 4, 5, 6, 7


def load(paths):
    out = []
    for p in paths:
        for line in open(p):
            if line.startswith("@"):
                out.append(json.loads(line[1:].strip()))
    return out


MEASURES = {
    "heads": lambda u: 1.0,
    "gold": lambda u: max(u[COST], 6),
    "attack + defense (the card, before)": lambda u: u[ATT] + u[DEF],
    "hp x attack (the practice players)": lambda u: u[HP] * u[ATT],
    "hp x (attack + defense) (the danger check)": lambda u: u[HP] * (u[ATT] + u[DEF]),
    "sqrt(hp x attack)": lambda u: (u[HP] * u[ATT]) ** 0.5,
}


def strike(attack, defense):
    """What one blow is worth against a typical foe: the rules' own hit chance and damage."""
    hit = min(90, max(30, 60 + 4 * (attack - defense))) / 100.0
    return hit * max(1, -(-attack // 2) - defense // 4)


def stats_worth(u, foe=(9, 6)):
    """From a fighter's own numbers: how many blows it can take, times what its blows do, evened out."""
    lasts = u[HP] / strike(foe[0], u[DEF])
    return (lasts * strike(u[ATT], foe[1])) ** 0.5


MEASURES["sqrt(blows it takes x harm it does)"] = stats_worth


def fit_line(x, y, steps=60):
    """Newton for P(win) = sigmoid(k * x + d)."""
    X = np.stack([x, np.ones_like(x)], 1)
    b = np.zeros(2)
    for _ in range(steps):
        p = 1 / (1 + np.exp(-X @ b))
        g = X.T @ (y - p)
        h = X.T @ (X * (p * (1 - p))[:, None]) + 1e-6 * np.eye(2)
        b += np.linalg.solve(h, g)
    return b


def score(x, y, b):
    p = np.clip(1 / (1 + np.exp(-(b[0] * x + b[1]))), 1e-6, 1 - 1e-6)
    return np.mean((p > 0.5) == (y > 0.5)), -np.mean(y * np.log(p) + (1 - y) * np.log(1 - p))


def fit(rows, y, train, wear, steps=1200):
    """One worth a kind; a leader multiplies the army instead (its kind's own factor). P(win) = sigmoid(k * log(ours / theirs) + d)."""
    kinds = sorted({u[0] for r in rows for u in r[0] + r[1]})
    at = {k: i for i, k in enumerate(kinds)}
    info = {u[0]: u for r in rows for u in r[0] + r[1]}
    n = len(kinds)
    M = [np.zeros((len(rows), n)) for _ in range(4)]      # their fighters, the foe's, their leaders, the foe's
    for i, r in enumerate(rows):
        for side in (0, 1):
            for u in r[side]:
                if u[LED] != 1:
                    M[side][i, at[u[0]]] += (u[HP] / u[FULL]) ** wear
                if u[LED]:
                    M[2 + side][i, at[u[0]]] = 1
    A, B, LA, LB = [m[train] for m in M]
    lead = np.array([info[k][LED] for k in kinds])
    use = np.ones(2 * n + 2)
    use[:n][lead == 1] = 0
    use[n:2 * n][lead == 0] = 0
    th = np.concatenate([np.log([max(whole(info[k]), 1) for k in kinds]), np.zeros(n), [6.0, 0.0]])
    m, v = np.zeros_like(th), np.zeros_like(th)
    for step in range(1, steps):
        W = np.exp(th[:n])
        a, b = A @ W, B @ W
        x = np.log(a / b) + (LA - LB) @ th[n:2 * n]
        e = 1 / (1 + np.exp(-(th[-2] * x + th[-1]))) - y[train]
        k = th[-2]
        g = use * np.concatenate([(e[:, None] * k * (A * W / a[:, None] - B * W / b[:, None])).mean(0),
                                  (e[:, None] * k * (LA - LB)).mean(0), [(e * x).mean(), e.mean()]])
        m, v = 0.9 * m + 0.1 * g, 0.99 * v + 0.01 * g * g
        th -= 0.03 * (m / (1 - 0.9 ** step)) / (np.sqrt(v / (1 - 0.99 ** step)) + 1e-8)
    W, c = np.exp(th[:n]), th[n:2 * n]
    x = np.log((M[0] @ W) / (M[1] @ W)) + (M[2] - M[3]) @ c
    return kinds, info, lead, W, np.exp(c), th[-2:], x


def whole(u):
    return stats_worth(u[:HP] + [u[FULL]] + u[FULL:])


def main():
    rows = load([a for a in sys.argv[1:] if not a.startswith("--")])
    y = np.array([r[2] for r in rows], float)
    test = np.arange(len(rows)) % 4 == 0
    print("%d battles, %d kept back to judge by; the first side wins %.0f%%" % (len(rows), test.sum(), 100 * y.mean()))
    print("%-46s %8s %9s" % ("measure", "right", "log loss"))
    say = lambda name, s: print("%-46s %7.1f%% %9.3f" % (name, 100 * s[0], s[1]))
    for name, f in MEASURES.items():
        x = np.array([np.log(sum(map(f, r[0])) / sum(map(f, r[1]))) for r in rows])
        say(name, score(x[test], y[test], fit_line(x[~test], y[~test])))
    if len(rows[0]) > 3:
        no_ruler = np.array([not any(u[LED] == 2 for u in r[0] + r[1]) for r in rows])      # that guess leaves rulers out
        x = np.log(np.clip([r[3] for r in rows], 1e-3, 1e3))
        say("the computer player's guess (no rulers)", score(x[test & no_ruler], y[test & no_ruler], fit_line(x[~test & no_ruler], y[~test & no_ruler])))
    best = None
    for wear in WEARS:
        got = fit(rows, y, ~test, wear)
        s = score(got[-1][test], y[test], got[-2])
        say("measured worth, a leader multiplies, wounds ^%.2f" % wear, s)
        if len(rows[0]) > 3:
            say("   the same, no rulers", score(got[-1][test & no_ruler], y[test & no_ruler], got[-2]))
        if best is None or s[1] < best[0]:
            best = (s[1], wear, got)
    _, wear, (kinds, info, lead, W, c, line, _) = best
    print("\nwounds ^%.2f, a lead is worth %.2f, the defender's edge %.2f" % (wear, line[0], -line[1]))
    seen = {k: sum(1 for r in rows for u in r[0] + r[1] if u[0] == k) for k in kinds}
    one = kinds.index("kingdom/spearmen")
    W = W / W[one] * 10      # the kingdom's Spearman is worth 10
    print("%-30s %6s %6s %8s %8s %6s %7s" % ("kind", "worth", "gold", "a gold", "by stats", "leads", "seen"))
    for i in sorted(range(len(kinds)), key=lambda i: (kinds[i].split("/")[0], lead[i], info[kinds[i]][COST])):
        u = info[kinds[i]]
        print("%-30s %6s %6d %8s %8.1f %6s %7d" % (kinds[i], "%.1f" % W[i] if lead[i] != 1 else "", u[COST], "%.2f" % (W[i] / max(u[COST], 1)) if lead[i] == 0 else "",
              whole(u) / whole(info["kingdom/spearmen"]) * 10, "x%.2f" % c[i] if lead[i] else "", seen[kinds[i]]))


main()
