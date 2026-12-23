#!/usr/bin/env python3
"""The proposed deep research trees (docs/design-notes/tech-trees-1222.md), as one table: every node of every faction.
This is the design's single source: it prints the node tables of the design note and draws one picture a faction.
  python3 tools/design/techtree_1222.py tables            > the markdown node lists (pasted into the design note)
  python3 tools/design/techtree_1222.py svg OUTDIR        one SVG a faction (tools/design/techtree_1222_png.js makes the PNGs)
  python3 tools/design/techtree_1222.py json              the same table as JSON
Nothing in the game reads this file: the game's own table is data/deep_paths.gd, written from it."""
import html
import json
import sys

# Standard pace prices by step (the design note, "The frame"): common lore, opening, work, oath, becoming, height.
PRICE = {"common": 20, "opening": 20, "work": 35, "oath": 30, "becoming": 60, "height": 90}
STEP_NAME = {"common": "Common Lore", "opening": "Opening (I)", "work": "Work (II)", "oath": "Oath", "becoming": "Becoming",
             "height": "Height (III)"}
# build: "today" the rule exists in the game; "small" a small new rule; "hook" waits on another lane's system (named in the text)

def road(rid, name, identity, colour, kind, nodes):
    steps = ["opening", "work", "work", "oath", "becoming", "height"]
    return {"id": rid, "name": name, "identity": identity, "colour": colour, "kind": kind,
            "nodes": [dict(step=s, name=n[0], text=n[1], build=n[2]) for s, n in zip(steps, nodes)]}


def common(nodes):
    return [dict(step="common", name=n[0], text=n[1], build=n[2], spine=n[3]) for n in nodes]


TREES = {
    "kingdom": {
        "faction": "Aurel Crown", "path": "the Sunstone Path", "own": "Scriptoria: every keep and citadel you hold yields 1 research.",
        "common": common([
            ("Field Surgeons", "Your wounded heal a quarter of their hit points each turn in a fort of yours (a tenth without this), and a tenth anywhere else on your own land.", "small", "mending"),
            ("Quartermasters", "Troops standing in your forts cost no upkeep, and every fort takes 1 more recruit a turn.", "hook", "supply"),
            ("Captains' Commissions", "Three commanders before the price rises (two without this), and a Banneret can be hired at a palisade.", "hook", "command"),
            ("Beacon Towers", "Each fort of yours sees two provinces out, and you are told the turn before when an army can reach a province of yours.", "small", "watch"),
        ]),
        "roads": [
            road("dawn", "the Dawn Road", "the Dawn Crown", "#d9a520", "transformation", [
                ("Dawn Chapels", "Teaches Sunlance. Sunstone Adepts can be recruited.", "today"),
                ("The Dawn Office", "Teaches the ritual Dawn Blessing: one army heals every turn while it lasts.", "today"),
                ("Hospitallers", "An army of yours that fought no battle this turn heals a tenth of its hit points wherever it stands, on enemy land too.", "small"),
                ("Oath of the Dawn", "Swears the Dawn Road. Tithe of Light: your capital earns 1 gold for every province you own.", "today"),
                ("Celestial Host", "Your people change: Spearmen become Sunspears, Seraphs join the roster, and your wounded heal 3 hit points a turn on your land (Hallowed Land).", "today"),
                ("The Noon Choir", "Teaches the greater working Sunburst, and every caster of yours gains Sun Mastery.", "today"),
            ]),
            road("forge", "the Forge Road", "the Iron Crown", "#6f7f8f", "transformation", [
                ("Remount Stables", "Knights cost 4 gold less.", "today"),
                ("Wardens of Law", "Teaches Shield of Law. Sunstone Adepts can be recruited.", "today"),
                ("Siege Foundry", "Siege Rams cost 10 gold (18 without this), and a ram counts for every 3 troops beside it (5 without this).", "small"),
                ("Oath of the Forge", "Swears the Forge Road. Deep Mines: every hills province you own earns 4 more gold.", "today"),
                ("Living Iron", "Your people change: Knights become Iron Knights, the Iron Colossus joins the roster, and your wounded in your forts heal to full each turn (the Forges).", "today"),
                ("The Iron Law", "Teaches the ritual Sanctum Ward and the greater working Bastion, and every caster of yours gains Law Mastery.", "today"),
            ]),
            road("writ", "the Road of Writs", "the Chartered Crown", "#3f7fbf", "great_work", [
                ("Market Charters", "Every plains province you own earns 2 more gold.", "today"),
                ("King's Highways", "Your armies can move two provinces in a turn inside your own land. Free if your ruler already holds King's Roads.", "today"),
                ("Watch Rolls", "The Watch in your provinces grows to 3 by itself and can be raised to 5, and a raise costs 3 gold.", "hook"),
                ("Oath of the Writ", "Swears the Road of Writs. The King's Peace: every province you own with no enemy army next to it earns 2 more gold.", "small"),
                ("The Great Charter", "Your people stay as they are, and the realm takes one mandate of your choice at no cost in ruler power.", "small"),
                ("Lords Lieutenant", "Commanders never get dearer however many you keep, and each one's army may hold 2 more units.", "hook"),
            ]),
            road("march", "the Road of Marches", "the Marcher Crown", "#a0522d", "great_work", [
                ("March Wardens", "A palisade costs 20 gold and is built in 1 turn (30 gold and 2 turns without this).", "small"),
                ("Drillyard", "Spearmen +3 maximum hit points.", "today"),
                ("Arbalests", "Crossbowmen +2 attack.", "today"),
                ("Oath of the March", "Swears the Road of Marches. March Law: a fort you capture takes recruits the turn after (3 turns without this), and land you capture starts with a Watch of 2.", "small"),
                ("The Ring of Keeps", "Your people stay as they are. A keep can be raised to a citadel (80 gold, 4 turns), and every keep and citadel of yours has 3 more wall strength.", "small"),
                ("The Royal Ordnance", "Your sieges deal twice their damage each turn, and walls you take stand repaired at once.", "small"),
            ]),
        ],
    },
    "beasts": {
        "faction": "Thornmane Clans", "path": "the Old Ways", "own": "Trophies: 1 research for every enemy fighter slain in a battle you win (at most 5 a battle), and 10 for a fort you take.",
        "common": common([
            ("Lick Wounds", "After a battle you win, every fighter of yours still standing heals a fifth of its hit points.", "small", "mending"),
            ("Living off the Land", "Your armies standing on land that is not yours cost no upkeep.", "hook", "supply"),
            ("Many Chiefs", "Three commanders before the price rises (two without this), and a Fang-Sworn can be hired wherever you can recruit.", "hook", "command"),
            ("Crows and Runners", "Your armies see two provinces out, and you see the size of every army next to your land.", "small", "watch"),
        ]),
        "roads": [
            road("grove", "the Grove Road", "the Thorn Clans", "#4f8f3f", "transformation", [
                ("Forest Stride", "Your armies can move two provinces in a turn through a forest you own into another forest.", "today"),
                ("Snare-Singers", "Teaches Briar Snare. Thornmane Shamans can be recruited.", "today"),
                ("The Pack Calls", "Teaches the ritual Call the Pack: Thornwolves join an army of yours.", "today"),
                ("Oath of the Grove", "Swears the Grove Road. Bounty of the Wild: every forest province you own earns 2 more gold.", "today"),
                ("Thorn Wild", "Your people change: Fangthrowers become Thornthrowers, Briarwardens join the roster, and one province you own turns to forest each turn (the Wild Spreads).", "today"),
                ("The Greenwrath Wakes", "Teaches the greater working Wake the Greenwrath, and every caster of yours gains Wild Mastery.", "today"),
            ]),
            road("blood", "the Blood Road", "the Blood Clans", "#b22222", "transformation", [
                ("Blood Levy", "Your regular recruits cost a fifth less and arrive missing a fifth of their hit points.", "today"),
                ("Blood-Letters", "Teaches Bloodbolt. Thornmane Shamans can be recruited.", "today"),
                ("The Rot-Gift", "Teaches the ritual Bloodrot: a curse that bites an enemy army every turn.", "today"),
                ("Oath of Blood", "Swears the Blood Road. Red Tithe: when you win a battle you take 2 gold for every enemy fighter slain.", "small"),
                ("Blood Pact", "Your people change: Tuskers become Bloodtuskers, Bloodsworn join the roster, and invaders of your land have 1 less morale (Dread Lands).", "today"),
                ("The Moon Turns Red", "Teaches the greater working Blood Moon, and every caster of yours gains Blood Mastery.", "today"),
            ]),
            road("raid", "the Raid Road", "the Raiding Clans", "#c9822b", "great_work", [
                ("Raiding Parties", "When your armies capture a province, you take gold equal to twice its income, once.", "today"),
                ("Bone Fangs", "Fangthrowers +2 attack.", "today"),
                ("Trophy Poles", "Trophies count double: 2 research for every enemy fighter slain in a battle you win (at most 10 a battle), 20 for a fort.", "small"),
                ("Oath of the Raid", "Swears the Raid Road. Plunder Rights: Raiding Parties pays every time you take a province, not once, and a rival's fort pays 20 gold more.", "small"),
                ("The Great Raid", "Your people stay as they are. Your armies can move two provinces in a turn through land you own into land you do not: a strike two deep.", "small"),
                ("Horn of the Hundred Clans", "Each time you take a rival's fort, a warband of two Tuskers and a Fangthrower joins you there.", "small"),
            ]),
            road("moot", "the Moot Road", "the Moot Clans", "#8b6f47", "great_work", [
                ("War Lodges", "Every province you have held for 3 turns takes 1 recruit a turn with no fort.", "small"),
                ("Boar Hide", "Tuskers +3 maximum hit points.", "today"),
                ("The Gathering", "A commander you hire brings two Tuskers with it.", "small"),
                ("Oath of the Moot", "Swears the Moot Road. Hearth-Right: every province you own earns 1 more gold.", "today"),
                ("The High Moot", "Your people stay as they are. Every commander of yours can recruit 1 regular unit a turn where it stands, as the Ninth Fang does.", "small"),
                ("The Hundred Banners", "Commanders cost half and never get dearer, and each one's army may hold 2 more units.", "hook"),
            ]),
        ],
    },
    "candlewake": {
        "faction": "Candlewake", "path": "the Pouring", "own": "The Dead Remember: every province of yours in Deep Wake yields 1 more research.",
        "common": common([
            ("Re-pouring", "In a harbour, each wounded regular unit of yours heals a fifth of its hit points a turn. Nowhere else: wax does not knit.", "small", "mending"),
            ("Corpse-Candles", "The risen (the dead raised by Harvest, the Wake and Raise the Snuffed) cost no upkeep.", "hook", "supply"),
            ("Pallbearers", "Three commanders before the price rises (two without this), and a Pallbearer can be hired wherever you can recruit.", "hook", "command"),
            ("Window-Lights", "You see into every province next to land of yours on the Wake-Line or in Deep Wake.", "small", "watch"),
        ]),
        "roads": [
            road("kept", "the Kept Road", "the Golden Wake", "#d4a017", "transformation", [
                ("Sitting Up Early", "The Wake-Line comes 1 turn sooner.", "today"),
                ("The Sealing", "Teaches Wax Skin. Chandler's Apprentices can be recruited.", "today"),
                ("The Calling-Up", "Teaches the ritual Raise the Snuffed: wax dead fight for you a few turns.", "today"),
                ("Oath of the Kept", "Swears the Kept Road. Meadow Wake: your Wake pays 1 gold where it cost 1, and the Wake-Line comes 1 turn sooner.", "today"),
                ("Golden Wake", "Your people change: Wickwardens become Combwardens, Amber Saints join the roster, and the dead rise from the Wake-Line too (the Long Sleep).", "today"),
                ("Candlemass", "Teaches the greater working Candlemass, and every caster of yours gains Wax Mastery.", "today"),
            ]),
            road("snuffed", "the Snuffed Road", "the Red Wake", "#c0392b", "transformation", [
                ("The Drawing", "Teaches Draw the Warmth. Chandler's Apprentices can be recruited.", "today"),
                ("Hungry Gleaners", "Gleaners +2 attack.", "today"),
                ("The Kindling Rite", "Teaches the ritual Kindle: one army gains 1 flame at once.", "today"),
                ("Oath of the Snuffed", "Swears the Snuffed Road. Pyre Roads: a win in your own Wake gives +2 flame instead of +1.", "today"),
                ("Red Wake", "Your people change: Gleaners become Red Gleaners, Pyre-Walkers join the roster, your flame burns to 4, and every Harvest raises one more (the Swelling).", "today"),
                ("Bonfire Night", "Teaches the greater working Bonfire Night, and every caster of yours gains Wick Mastery.", "today"),
            ]),
            road("procession", "the Procession Road", "the Long Procession", "#7d6b8f", "great_work", [
                ("Lych-Ways", "In Deep Wake the dead rise every 3 turns (every 5 without this).", "small"),
                ("Thicker Tallow", "Wickwardens +3 maximum hit points.", "today"),
                ("Grave-Gleaning", "An army led by a Lamplighter raises 1 Wickwarden when it wins a battle against a rival's army of four or more, once a turn. Never from a Free Hold.", "small"),
                ("Oath of the Procession", "Swears the Procession Road. Death-Duty: when a province of yours reaches the Wake-Line, a Wickwarden rises there, once.", "small"),
                ("The Long Procession", "Your people stay as they are. Candlebeasts can be poured on the Wake-Line too, not only in Deep Wake.", "small"),
                ("Nothing Wasted", "When an army of yours is destroyed, half its Wickwardens rise at your capital two turns later.", "small"),
            ]),
            road("lamp", "the Lamp Road", "the Lamplit", "#e0b050", "great_work", [
                ("Lamp-Posts", "A province you capture is a harbour for your armies for the 2 turns after you take it.", "small"),
                ("Brighter Flare", "A Hundred-Wick's Flare deals 1 more damage to each enemy it burns.", "today"),
                ("Wick-Trimmers", "An army led by any commander of yours never falls below flame 1, so it never gutters.", "hook"),
                ("Oath of the Lamp", "Swears the Lamp Road. The Lit Way: your armies can move two provinces in a turn from one harbour of yours to another.", "small"),
                ("The Beacon Chain", "Your people stay as they are. Every province next to a fort of yours is a harbour.", "small"),
                ("The Noon That Never Ended", "On your own land your flames never fall.", "small"),
            ]),
        ],
    },
}


def tables():
    out = []
    for fid, t in TREES.items():
        total = sum(PRICE[n["step"]] for n in t["common"]) + sum(PRICE[n["step"]] for r in t["roads"] for n in r["nodes"])
        out.append(f"### {t['faction']}: {t['path']} (28 nodes, {total} research at list price)\n")
        out.append(f"Their own source of research: **{t['own']}**\n")
        out.append("| node | step | cost | what it does | road | closed by |\n|---|---|---|---|---|---|")
        for n in t["common"]:
            out.append(f"| **{n['name']}** | Common Lore ({n['spine']}) | {PRICE['common']} | {n['text']}{_tag(n)} | none: open to every road | nothing |")
        for r in t["roads"]:
            others = [x["name"] for x in t["roads"] if x is not r]
            for n in r["nodes"]:
                closed = "nothing" if n["step"] in ("opening", "work") else "swearing any other Oath"
                if n["step"] == "oath":
                    closed += "; swearing it closes the Oath, Becoming and Height of " + ", ".join(others)
                out.append(f"| **{n['name']}** | {STEP_NAME[n['step']]} | {PRICE[n['step']]} | {n['text']}{_tag(n)} | {r['name']} ({r['identity']}) | {closed} |")
        out.append("")
    return "\n".join(out)


def _tag(n):
    return {"today": "", "small": " *(new rule)*", "hook": " *(grows another lane's system)*"}[n["build"]]


def svg(fid):
    t = TREES[fid]
    W, H = 1600, 860
    card_w, card_h, gap = 200, 92, 28
    x0, y0 = 232, 250
    e = html.escape
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="DejaVu Sans, sans-serif">',
         f'<rect width="{W}" height="{H}" fill="#f6f1e4"/>',
         f'<text x="40" y="52" font-size="30" font-weight="bold" fill="#2b2118">{e(t["faction"])}: {e(t["path"])}, the deep tree (proposed)</text>',
         f'<text x="40" y="76" font-size="15" fill="#5a4a3a">28 nodes. Swear one Oath: the other three roads close past their Works.</text>',
         f'<text x="40" y="95" font-size="13" fill="#5a4a3a">Their own research: {e(t["own"])}</text>']
    # common lore row
    s.append(f'<text x="40" y="128" font-size="17" font-weight="bold" fill="#2b2118">Common Lore</text>')
    s.append(f'<text x="40" y="148" font-size="12" fill="#5a4a3a">open to all, {PRICE["common"]} each</text>')
    for i, n in enumerate(t["common"]):
        x = x0 + i * (card_w + gap)
        s += _card(x, 104, card_w, 74, "#fffaf0", "#8a7a5a", n["name"], f'{n["spine"]} · {PRICE["common"]}', n["text"], n["build"])
    heads = ["Opening (I)", "Work (II)", "Work (II)", "the Oath", "the Becoming", "the Height (III)"]
    for i, hname in enumerate(heads):
        x = x0 + i * (card_w + gap)
        s.append(f'<text x="{x + card_w / 2}" y="{y0 - 22}" font-size="14" text-anchor="middle" fill="#5a4a3a">{hname}</text>')
    lock_x = x0 + 3 * (card_w + gap) - gap / 2
    s.append(f'<line x1="{lock_x}" y1="{y0 - 12}" x2="{lock_x}" y2="{y0 + 4 * (card_h + 46) - 30}" stroke="#2b2118" stroke-width="2" stroke-dasharray="7 6"/>')
    s.append(f'<text x="{lock_x + 6}" y="{y0 - 42}" font-size="13" fill="#2b2118" font-weight="bold">one Oath only: everything right of this line on the other three roads closes</text>')
    for j, r in enumerate(t["roads"]):
        y = y0 + j * (card_h + 46)
        s.append(f'<rect x="20" y="{y - 8}" width="{W - 40}" height="{card_h + 16}" rx="10" fill="{r["colour"]}" opacity="0.13"/>')
        s.append(f'<text x="34" y="{y + 30}" font-size="15" font-weight="bold" fill="#2b2118">{e(r["name"])}</text>')
        s.append(f'<text x="34" y="{y + 50}" font-size="12.5" fill="#2b2118">"{e(r["identity"])}"</text>')
        s.append(f'<text x="34" y="{y + 68}" font-size="11" fill="#5a4a3a">{"transformation" if r["kind"] == "transformation" else "stays as it is"}</text>')
        for i, n in enumerate(r["nodes"]):
            x = x0 + i * (card_w + gap)
            if i > 0:
                s.append(f'<line x1="{x - gap}" y1="{y + card_h / 2}" x2="{x}" y2="{y + card_h / 2}" stroke="{r["colour"]}" stroke-width="4"/>')
            fill = "#fffaf0" if n["step"] in ("opening", "work") else "#fff3c9" if n["step"] == "oath" else "#ffe9a8"
            s += _card(x, y, card_w, card_h, fill, r["colour"], n["name"], f'{STEP_NAME[n["step"]].split(" (")[0]} · {PRICE[n["step"]]}', n["text"], n["build"],
                       bold=n["step"] in ("oath", "becoming"))
    s.append(f'<text x="40" y="{H - 44}" font-size="13" fill="#5a4a3a">Prices at Standard pace. Breadth: every road opened beyond your first adds 10 to the price of everything. '
             'A typical 40-turn game buys the Common Lore, one road whole and three or four steps of another: 14 of 28.</text>')
    s.append(f'<text x="40" y="{H - 22}" font-size="13" fill="#5a4a3a">Dot: grey = the rule is in the game today, green = a small new rule, blue = grows another lane\'s system (healing, upkeep, commanders, levies).</text>')
    s.append("</svg>")
    return "\n".join(s)


def _wrap(text, n):
    words, lines, cur = text.split(), [], ""
    for w in words:
        if len(cur) + len(w) + 1 > n:
            lines.append(cur)
            cur = w
        else:
            cur = (cur + " " + w).strip()
    lines.append(cur)
    return lines


def _card(x, y, w, h, fill, stroke, name, sub, text, build, bold=False):
    e = html.escape
    dot = {"today": "#8a8a8a", "small": "#3f9f4f", "hook": "#3f6fbf"}[build]
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="{fill}" stroke="{stroke}" stroke-width="{3 if bold else 1.6}"/>',
           f'<circle cx="{x + w - 12}" cy="{y + 12}" r="5" fill="{dot}"/>',
           f'<text x="{x + 9}" y="{y + 19}" font-size="12.5" font-weight="bold" fill="#2b2118">{e(name)}</text>',
           f'<text x="{x + 9}" y="{y + 33}" font-size="10.5" fill="#7a6a4a">{e(sub)}</text>']
    lines = _wrap(text, 37)
    room = int((h - 40) / 11.5)
    if len(lines) > room:
        lines = lines[:room]
        lines[-1] = lines[-1][:36].rstrip(" ,.") + "…"
    for k, line in enumerate(lines):
        out.append(f'<text x="{x + 9}" y="{y + 47 + k * 11.5}" font-size="9.6" fill="#3a2f25">{e(line)}</text>')
    return out


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "tables"
    if what == "tables":
        print(tables())
    elif what == "json":
        print(json.dumps({"price": PRICE, "trees": TREES}, indent=1))
    elif what == "svg":
        names = {"kingdom": "crown", "beasts": "clans", "candlewake": "candlewake"}
        for fid in TREES:
            with open(f"{sys.argv[2]}/tree_{names[fid]}.svg", "w") as f:
                f.write(svg(fid))
