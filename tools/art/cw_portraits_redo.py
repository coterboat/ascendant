#!/usr/bin/env python3
"""Builds the review batch review/cw_portraits_redo: the two Candlewake portraits the owner rejected in cw_portraits_alt (12-22),
redone with that batch's own recipe (a Ludo /assets/image/edit of a crop of canon concept art, then 384x512 webp on the indigo
ground), changing only what his note asked. It is also the batch's **Redo rejected** action, which cw_portraits_alt never had.

  python3 tools/art/cw_portraits_redo.py                    build the batch: two takes of each item (skips takes already there)
  python3 tools/art/cw_portraits_redo.py --regen            re-roll what review/cw_portraits_redo/rejected.json lists; each
                                                            item's note is added to its prompt; the old takes move to .takes/
  python3 tools/art/cw_portraits_redo.py --regen --takes 3  that many new takes of each (1 to 4)
  python3 tools/art/cw_portraits_redo.py --dry-run          print the prompts and the sources, call nothing
  python3 tools/art/cw_portraits_redo.py --refs-only        write the reference crops and stop (free)

Needs Pillow. Spends Ludo credits (about 1 an edit); --cap N (default 30) stops before the run would pass N. The key is read from
LUDO_API_KEY or .env.local; a cloud session whose proxy signs api.ludo.ai needs none. Nothing is installed: Install accepted is
the Review Table's own `review.py apply`. Every call is a row in review/cw_portraits_redo/COST.md.
"""
import argparse
import base64
import io
import json
import os
import sys
import time
import urllib.error
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
API = "https://api.ludo.ai/api"
BATCH = "cw_portraits_redo"
OUT = os.path.join(ROOT, "review", BATCH)
LORE = "assets/_concept/lore/candlewake/"
OLD = "review/cw_portraits_alt/candlewake_units/"
BACKDROP = (38, 35, 62)  # the shipped portraits' indigo (tools/art/candlewake_from_canon.py)
SIZE = (384, 512)
EDIT_COST = 1.0  # what /assets/image/edit was charged in cw_portraits_alt's COST.md; the cap counts with it

# The style sentence and each subject sentence are cw_portraits_alt's, word for word. Only the framing (Hundred-Wick) and the
# mood (Tallow Stag) changed, as the owner's notes asked.
STYLE = ("Cel-shaded portrait of bright high fantasy: three-quarter view facing left, thick clean dark outline, flat saturated "
    "colours with one hard shadow tone and one highlight tone, bold simple shapes, plain softly graded deep indigo background.")
CLOSE = ("Redraw this as a close head-and-shoulders portrait: zoom in so the head fills the upper half of the frame and the "
    "shoulders reach the bottom edge, the eyes or the hollow's light at about 38% from the top.")
WIDE = ("Redraw this pulled well back, not a close-up: the whole upper body of the creature in frame with clear indigo space "
    "above and beside it, so every one of the hooded wax shells fused into it can be seen and counted, at least six of them, "
    "from the tallest hood at its crest down past the shells on its shoulders and flanks to where the wax runs off its waist.")
ITEMS = [
    {"id": "hundred_wick", "label": "Hundred-Wick, pulled back",
     "note": "needs to be further zoomed out to show all of the different conjoined candlewick entities",
     "changed": "Only the framing: pulled back from the one hood of the old take to the whole fused mass, so each shell shows.",
     "prompt": WIDE + " " + STYLE + " Keep the subject as drawn: the Hundred-Wick of the Candlewake, a huge fused mass of poured "
        "ivory wax over a soot-black under-body, many hooded hollow shells melted together into one giant body with broad slumped "
        "shoulders, each hood an empty black hollow with a small lilac light inside, a crest of many short black wicks with small "
        "lilac flames along its head and shoulders, wax running in thick drips. One body, never a pile of heads. No face, no "
        "eyes, no skull, no bones, no text.",
     "sources": [
        {"ref": "hundred_wick_host.png", "from": LORE + "candlewake_host_war.png", "box": (1130, 60, 1494, 546),
         "says": "the figure in candlewake_host_war.png (the old take's source), the whole figure this time"},
        {"ref": "hundred_wick_codex.png", "from": LORE + "candlewake_hundred_wick__codex.png", "box": (560, 0, 1340, 941),
         "says": "the torso of candlewake_hundred_wick__codex.png (canon; \"codex is great as is\")"}]},
    {"id": "tallow_stag", "label": "Tallow Stag, more dead",
     "note": "this but make it look more dead/undead, it looks too 'at peace'",
     "changed": "Only the mood: the same stag, drawn dead. Gaunt, head low, jaw slack, the wax split over the black frame.",
     "prompt": CLOSE + " " + STYLE.replace("three-quarter view", "head and shoulders, three-quarter view") +
        " Keep the subject as drawn: the Tallow Stag of the Candlewake, the head and shoulders of a great stag made of poured ivory "
        "wax over a soot-black frame, wide antlers of dripping wax tipped with small lilac candle flames, hollow sockets where "
        "the eyes would be with a small lilac light inside. Make it plainly a dead thing that still walks, menacing, not calm "
        "and not at peace: gaunt and sunken, the head hung low and thrust forward, the jaw hanging slack and open with wax "
        "dripping from it, the wax of the face and neck cracked and torn away in places so the soot-black frame shows through, "
        "the ears ragged, the eye sockets deep empty black pits with only a cold pinprick of lilac light. No living eyes, no "
        "pupils, no gentle expression. Not a skull, no bones. No text.",
     "sources": [
        {"ref": "tallow_stag_old_t1.png", "from": OLD + "tallow_stag_t1.webp", "box": None,
         "lead": "Keep this picture's framing, antlers, thick outline and colours, and redraw the stag's head and neck as a rotting "
            "dead thing risen again: the head drooping low on a sagging neck, the jaw hanging open and slack with long strings of "
            "wax, the cheeks caved in, the ears torn and drooping, half the wax of the face sloughed off the soot-black frame.",
         "says": "the rejected take itself (\"this but...\")"},
        {"ref": "tallow_stag_codex.png", "from": LORE + "candlebeast_tallow_stag__codex.png", "box": (870, 60, 1410, 780),
         "says": "the head of candlebeast_tallow_stag__codex.png (canon; the old take's source)"}]},
]
CONTEXT = ("Redo of a portrait you rejected in cw_portraits_alt on 12-22. Your note: \"%s\". %s Still an alternate on the "
    "unjudged Candlewake base (ASC-CW-BASE). In game now: %s `0` shows it.")
IN_GAME = {"hundred_wick": "the cut from your concept art that you accepted in cw_from_canon.",
    "tallow_stag": "no file; the army card draws a placeholder silhouette, so there is nothing for"}


def key():
    k = os.environ.get("LUDO_API_KEY", "")
    env = os.path.join(ROOT, ".env.local")
    if not k and os.path.exists(env):
        for line in open(env):
            if line.startswith("LUDO_API_KEY="):
                k = line.split("=", 1)[1].strip().strip('"')
    return k or "proxy-injected"  # a cloud session's proxy puts the real key on the request


def call(method, path, body=None, timeout=90):
    req = urllib.request.Request(API + path, data=json.dumps(body).encode() if body is not None else None, method=method)
    req.add_header("Authorization", "ApiKey " + key())
    req.add_header("Content-Type", "application/json")
    for attempt in range(8):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")[:300]
            if e.code in (429, 500, 502, 503, 504) and attempt < 7:
                time.sleep(10 * (attempt + 1))
                continue
            raise RuntimeError("%s %s -> %s %s" % (method, path, e.code, msg))
        except (urllib.error.URLError, TimeoutError, OSError):
            if attempt < 7:
                time.sleep(5 * (attempt + 1))
                continue
            raise


def balance():
    c = call("GET", "/assets/account").get("credits", {})
    for k in ("balance", "remaining", "available", "credits"):
        if isinstance(c, dict) and isinstance(c.get(k), (int, float)):
            return float(c[k])
    return float(c) if isinstance(c, (int, float)) else None


def edit(image_uri, prompt, request_id):
    job = call("POST", "/assets/image/edit", {"image": image_uri, "prompt": prompt, "n": 1, "augment_prompt": False,
        "request_id": request_id})
    while job.get("status") not in ("succeeded", "failed", "canceled"):
        job = call("GET", "/assets/jobs/%s?wait=55" % job["id"], timeout=90)
    if job["status"] != "succeeded":
        raise RuntimeError("job %s %s: %s" % (job.get("id"), job["status"], job.get("error")))
    res = job["result"]
    res = res.get("results", res.get("images", res)) if isinstance(res, dict) else res
    url = res[0]["url"] if isinstance(res, list) else res["url"]
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read(), job.get("credits_charged", job.get("credits"))


def make_ref(src):
    """The reference the edit starts from: the crop, centred on a 768x1024 indigo ground (3:4, like the portrait)."""
    from PIL import Image
    im = Image.open(os.path.join(ROOT, src["from"])).convert("RGB")
    if src["box"]:
        im = im.crop(src["box"])
    canvas = Image.new("RGB", (768, 1024), BACKDROP)
    k = min(768.0 / im.width, 1024.0 / im.height)  # fill the ground, a small crop scaled up
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    canvas.paste(im, ((768 - im.width) // 2, (1024 - im.height) // 2))
    os.makedirs(os.path.join(OUT, "ref"), exist_ok=True)
    path = os.path.join(OUT, "ref", src["ref"])
    canvas.save(path)
    return path


def to_portrait(raw, dest):
    """What came back, cut to 3:4 about its centre and saved 384x512 webp like every portrait."""
    from PIL import Image
    im = Image.open(io.BytesIO(raw)).convert("RGB")
    w, h = im.size
    if w * 4 > h * 3:
        nw = h * 3 // 4
        im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    else:
        nh = w * 4 // 3
        im = im.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    im.resize(SIZE, Image.LANCZOS).save(dest, "WEBP", quality=90)


def cost_row(item, credits, before, after):
    path = os.path.join(OUT, "COST.md")
    if not os.path.exists(path):
        open(path, "w").write("# %s: Ludo credits\n\n| batch | item | endpoint | credits | balance before | balance after | when |\n"
            "|---|---|---|---|---|---|---|\n" % BATCH)
    f = lambda v: "?" if v is None else ("%.2f" % v if v == credits else "%.1f" % v)
    open(path, "a").write("| %s | %s | /assets/image/edit | %s | %s | %s | %s |\n" % (BATCH, item, f(credits), f(before), f(after),
        time.strftime("%Y-%m-%d %H:%M", time.gmtime())))


def take_file(item_id, n):
    return "candlewake_units/%s_t%d.webp" % (item_id, n)


def write_batch(prompts):
    """batch.json from what is on disk: an item per unit, its takes beside it, and the two actions."""
    items = []
    for it in ITEMS:
        files = [take_file(it["id"], n) for n in range(1, 9) if os.path.exists(os.path.join(OUT, take_file(it["id"], n)))]
        if not files:
            continue
        made = prompts.get(it["id"], {})
        items.append({"id": it["id"], "kind": "image", "label": "[alternate, redo] " + it["label"], "file": files[0],
            "group": "candlewake_units", "text": made.get(files[0], {}).get("prompt", it["prompt"]),
            "takes": [{"file": f, "label": "take %d" % (i + 2), "prompt": made.get(f, {}).get("prompt", it["prompt"])}
                for i, f in enumerate(files[1:])],
            "target": "assets/portraits/candlewake/%s.webp" % it["id"],
            "meta": {"context": CONTEXT % (it["note"], it["changed"], IN_GAME[it["id"]]),
                "take_info": {f: made[f]["from"] for f in files if f in made},
                "made_with": "/assets/image/edit, tools/art/cw_portraits_redo.py", "redo_of": "cw_portraits_alt/" + it["id"],
                "owner_note": it["note"], "status": "alternate", "waits_on": "ASC-CW-BASE"}})
    batch = {"batch": BATCH, "title": "Candlewake portraits, redo: the Hundred-Wick pulled back, the Tallow Stag more dead",
        "note": "The two portraits rejected in cw_portraits_alt on 12-22, redone from the same canon pictures with only the "
            "note's change. 384x512 webp on the indigo ground, two takes each. Install copies the kept take to "
            "assets/portraits/candlewake/, where Art.portrait finds it with no code change.",
        "items": items,
        "actions": [
            {"id": "install", "kind": "install", "label": "Install accepted",
             "help": "Copy the kept takes to assets/portraits/candlewake/ (then open the project in Godot 4.5 to import them)",
             "cmd": ["python3", "tools/review/review.py", "apply", BATCH],
             "options": [{"flag": "--dry-run", "label": "Dry run", "type": "bool", "default": False}]},
            {"id": "regen", "kind": "regen", "label": "Redo rejected",
             "help": "Roll new takes of every rejected portrait with Ludo, your note added to the prompt (about 1 credit a take)",
             "cmd": ["python3", "tools/art/cw_portraits_redo.py", "--regen"], "spends": True,
             "options": [{"flag": "--takes", "label": "Takes per portrait", "type": "int", "default": 2, "min": 1, "max": 4},
                {"flag": "--cap", "label": "Stop before this many credits", "type": "int", "default": 30, "min": 1, "max": 60},
                {"flag": "--dry-run", "label": "Dry run (prints the prompts)", "type": "bool", "default": False}]}]}
    json.dump(batch, open(os.path.join(OUT, "batch.json"), "w"), indent=1, ensure_ascii=False)


def lead(src, prompt):
    """A source that is already a portrait (the rejected take) is told what to keep before the prompt says what to change."""
    return (src["lead"] + " " + prompt) if src.get("lead") else prompt


def load_prompts():
    p = os.path.join(OUT, "prompts.json")
    return json.load(open(p)) if os.path.exists(p) else {}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--regen", action="store_true")
    ap.add_argument("--takes", type=int, default=2)
    ap.add_argument("--cap", type=float, default=30.0)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--refs-only", action="store_true")
    ap.add_argument("--only", default="", help="one item id")
    a = ap.parse_args()
    takes = max(1, min(4, a.takes))
    os.makedirs(OUT, exist_ok=True)
    prompts = load_prompts()
    jobs = []  # (item, take number, source, prompt)
    if a.regen:
        rej = os.path.join(OUT, "rejected.json")
        rejected = json.load(open(rej)) if os.path.exists(rej) else []
        if not rejected:
            print("Nothing is rejected in %s: nothing to redo." % BATCH)
            return 0
        by_id = {it["id"]: it for it in ITEMS}
        for r in rejected:
            it = by_id.get(r.get("id"))
            if it is None:
                continue
            note = (r.get("note") or "").strip()
            prompt = (r.get("text") or it["prompt"])
            if note:
                prompt += " The art director's note on the last take, to follow: " + note
            print("%s: %s" % (it["id"], ("note: " + note) if note else "no note; the same prompt again"))
            for n in range(1, takes + 1):
                src = it["sources"][(n - 1) % len(it["sources"])]
                jobs.append((it, n, src, lead(src, prompt)))
    else:
        for it in ITEMS:
            for n, src in enumerate(it["sources"], 1):
                if not os.path.exists(os.path.join(OUT, take_file(it["id"], n))):
                    jobs.append((it, n, src, lead(src, it["prompt"])))
    jobs = [j for j in jobs if not a.only or j[0]["id"] == a.only]
    if a.refs_only or a.dry_run:
        for it, n, src, prompt in jobs:
            print("%s take %d  from %s\n  %s\n" % (it["id"], n, make_ref(src) if a.refs_only else src["from"], prompt))
        print("%d edits, about %.0f credits. Nothing was called." % (len(jobs), len(jobs) * EDIT_COST))
        return 0
    if len(jobs) * EDIT_COST > a.cap:
        print("%d edits would pass the cap of %.0f credits: nothing was called." % (len(jobs), a.cap))
        return 1
    if a.regen:  # the takes being replaced step aside, as "rejected in round N" (tools/review/README.md, Takes)
        for iid in sorted({j[0]["id"] for j in jobs}):
            keep = os.path.join(OUT, "candlewake_units", ".takes")
            os.makedirs(keep, exist_ok=True)
            rounds = [int(f.rsplit(".r", 1)[1].split(".")[0]) for f in os.listdir(keep) if f.startswith(iid + "_t1.r")]
            r = max(rounds + [0]) + 1
            for n in range(1, 9):
                old = os.path.join(OUT, take_file(iid, n))
                if os.path.exists(old):
                    os.replace(old, os.path.join(keep, "%s_t1.r%d%s.webp" % (iid, r, "" if n == 1 else "_%d" % n)))
                    prompts.get(iid, {}).pop(take_file(iid, n), None)
    spent = 0.0
    stamp = time.strftime("%m%d%H%M%S", time.gmtime())
    for it, n, src, prompt in jobs:
        ref = make_ref(src)
        uri = "data:image/png;base64," + base64.b64encode(open(ref, "rb").read()).decode()
        before = balance()
        print("%s take %d: editing %s ..." % (it["id"], n, src["ref"]), flush=True)
        raw, charged = edit(uri, prompt, "asc-cwredo-%s-t%d-%s" % (it["id"], n, stamp))
        after = balance()
        credits = float(charged) if isinstance(charged, (int, float)) else EDIT_COST
        spent += credits
        to_portrait(raw, os.path.join(OUT, take_file(it["id"], n)))
        cost_row(it["id"], credits, before, after)
        prompts.setdefault(it["id"], {})[take_file(it["id"], n)] = {"prompt": prompt, "from": "from " + src["says"]}
        json.dump(prompts, open(os.path.join(OUT, "prompts.json"), "w"), indent=1, ensure_ascii=False)
        write_batch(prompts)
        print("  -> review/%s/%s  (%.2f credits, %.2f this run)" % (BATCH, take_file(it["id"], n), credits, spent), flush=True)
    write_batch(prompts)
    print("Done: %d takes, %.2f credits. Open the Review Table: python3 tools/review/review.py serve --open" % (len(jobs), spent))
    return 0


if __name__ == "__main__":
    sys.exit(main())
