#!/usr/bin/env python3
"""Turns one Playtest Notes session into a Markdown page.

    python tools/playtest/read.py <session folder>     writes <session folder>/session.md and prints its path
    python tools/playtest/read.py                      the newest session on this computer
    add --print to print the page instead

A session folder is what the game writes while somebody plays (F2 takes a note): user://playtest/<UTC start time>/, on Windows
%APPDATA%\\Godot\\app_userdata\\Ascendant\\playtest\\. The page has the notes in order with their pictures, then what the log suggests:
where the player stalled, what they clicked that did nothing, how they left, and any error. Standard library only.
"""
import json
import os
import sys
from collections import Counter
from pathlib import Path

GAME = "Ascendant"
LONG_LISTS = 10


def newest_session():
    if sys.platform == "win32":
        base = Path(os.environ.get("APPDATA", ""), "Godot")
    elif sys.platform == "darwin":
        base = Path.home() / "Library/Application Support/Godot"
    else:
        base = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share", "godot")
    root = base / "app_userdata" / GAME / "playtest"
    found = sorted(p for p in root.glob("*") if (p / "session.jsonl").exists())
    if not found:
        sys.exit(f"No session found in {root}")
    return found[-1]


def clock(seconds):
    seconds = int(seconds)
    return f"{seconds // 60}:{seconds % 60:02d}"


def one_line(text):
    return " ".join(str(text).split())


def read_log(folder):
    rows, broken = [], 0
    path = folder / "session.jsonl"
    if not path.exists():
        return rows, broken
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        try:
            row = json.loads(line)
            row["t"], row["event"] = float(row["t"]), str(row["event"])
            rows.append(row)
        except (ValueError, KeyError, TypeError):
            broken += 1  # a crash can cut the last line short
    return rows, broken


def read_notes(folder):
    notes = []
    for path in sorted(folder.glob("[0-9][0-9][0-9]*.json")):
        try:
            notes.append((path, json.loads(path.read_text(encoding="utf-8"))))
        except ValueError:
            notes.append((path, None))
    return notes


def note_lines(folder, path, note):
    if note is None:
        return [f"### {path.stem}: could not be read", ""]
    game = note.get("game") or {}
    where = note.get("screen", "?")
    if game:
        where += f", turn {game.get('turn', '?')}"
    out = [f"### Note {note.get('note', path.stem)} at {clock(note.get('seconds', 0))}", "",
           "> " + (one_line(note.get("words", "")) or "*(no words, picture only)*"), "", f"On: {where}", ""]
    picture = note.get("picture")
    if picture and (folder / picture).exists():
        out += [f"![Note {note.get('note', '')}]({picture})", ""]
    if game.get("orders"):
        out += ["Orders given so far this turn:", ""] + [f"- {one_line(o)}" for o in game["orders"]] + [""]
    actions = note.get("last_actions") or []
    if actions:
        out += ["Just before (newest last):", ""]
        out += [f"- {clock(a.get('t', 0))} {one_line(a.get('did', ''))}" for a in actions] + [""]
    if game.get("save"):
        out += [f"The game as it stood when this turn began is in `{path.name}` under `game.save`.", ""]
    return out


def log_lines(rows, broken):
    out = ["## What the log suggests", ""]
    by = lambda event: [r for r in rows if r["event"] == event]

    out += ["### Where the player stalled", ""]
    pauses = [p for p in by("pause") if not p.get("away")]
    for p in sorted(pauses, key=lambda r: -r.get("seconds", 0))[:LONG_LISTS]:
        out.append(f"- {p.get('seconds')} s without touching anything, until {clock(p['t'])}, on: {p.get('screen')}")
    away = [p for p in by("pause") if p.get("away")]
    if away:
        out.append(f"- (and {len(away)} longer breaks with another window in front)")
    out += ["- No pause over 20 seconds in a game."] if not pauses and not away else []
    turns = by("turn_resolved")
    starts = sorted(by("game_started") + turns, key=lambda r: r["t"])
    lengths = [(b["t"] - a["t"], b.get("turn")) for a, b in zip(starts, starts[1:]) if b["event"] == "turn_resolved"]
    if lengths:
        slow = max(lengths)
        out.append(f"- {len(lengths)} turns played; the longest was turn {slow[1]}, {clock(slow[0])}.")

    out += ["", "### Clicks that did nothing", ""]
    dead = Counter((c.get("on"), c.get("screen")) for c in by("click_did_nothing"))
    out += [f"- {n}x {one_line(on)}, on: {screen}" for (on, screen), n in dead.most_common(LONG_LISTS)] or ["- None."]

    out += ["", "### Deaths and endings", ""]
    ends = []
    for r in rows:
        if r["event"] == "turn_resolved" and r.get("rulers_died"):
            ends.append(f"- {clock(r['t'])} turn {r.get('turn')}: a ruler fell ({', '.join(r['rulers_died'])})")
        elif r["event"] == "game_over":
            ends.append(f"- {clock(r['t'])} the game ended on turn {r.get('turn')}: "
                        + ("the player won" if r.get("won") else f"won by {r.get('winner') or 'nobody'}"))
        elif r["event"] == "left_game":
            ends.append(f"- {clock(r['t'])} left an unfinished game on turn {r.get('turn')}")
    out += ends or ["- None."]

    out += ["", "### How it ended", ""]
    quits = by("quit")
    if quits:
        q = quits[-1]
        left = q.get("unfinished_game")
        out.append(f"- Quit at {clock(q['t'])} on: {q.get('screen')} ({q.get('how')})"
                   + (f", with a game running on turn {left.get('turn')}" if left else ""))
        before = [r for r in rows if r["event"] in ("pause", "click_did_nothing", "error", "note") and q["t"] - r["t"] <= 60]
        if before:
            out.append("- In the last minute: " + ", ".join(r["event"].replace("_", " ") for r in before))
    else:
        out.append("- No quit was written: the game crashed, was killed, or is still running.")

    out += ["", "### Errors", ""]
    repeats = {r.get("text"): r.get("times") for r in by("error_repeats")}
    out += [f"- {clock(e['t'])} {one_line(e.get('text'))}" + (f" ({repeats[e['text']]} times)" if e.get("text") in repeats else "")
            for e in by("error")] or ["- None."]
    if broken:
        out.append(f"- {broken} line(s) of the log could not be read.")

    out += ["", "### Screens, by time spent", ""]
    spent, at, last = Counter(), None, 0.0
    for r in rows:
        if r["event"] == "screen_entered":
            at, last = r.get("screen"), r["t"]
        elif r["event"] in ("screen_left", "quit") and at:
            spent[at] += r["t"] - last
            at = None
    out += [f"- {clock(s)} {screen}" for screen, s in spent.most_common(LONG_LISTS)] or ["- Nothing."]
    return out + [""]


def page(folder):
    rows, broken = read_log(folder)
    notes = read_notes(folder)
    started = next((r for r in rows if r["event"] == "session_started"), {})
    build = started.get("build") or {}
    length = clock(rows[-1]["t"]) if rows else "?"
    out = [f"# {GAME} playtest, {started.get('utc', folder.name)}", "",
           f"{length} long, {len(notes)} note(s). Build: {build.get('version', '?')}, commit {str(build.get('commit', '?'))[:10]}. "
           f"{started.get('system', '')}", "", "## The notes", ""]
    for path, note in notes:
        out += note_lines(folder, path, note)
    if not notes:
        out += ["No notes were taken.", ""]
    return "\n".join(out + log_lines(rows, broken))


def main():
    args = [a for a in sys.argv[1:] if a != "--print"]
    if any(a in ("-h", "--help") for a in args) or len(args) > 1:
        sys.exit(__doc__)
    folder = Path(args[0]) if args else newest_session()
    if not folder.is_dir():
        sys.exit(f"Not a folder: {folder}")
    text = page(folder)
    if "--print" in sys.argv:
        sys.stdout.reconfigure(encoding="utf-8")
        print(text)
        return
    target = folder / "session.md"
    target.write_text(text, encoding="utf-8")
    print(target)


if __name__ == "__main__":
    main()
