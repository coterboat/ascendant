#!/usr/bin/env python3
"""The hired commanders' art and each people's own music (12-30, Alex: "get art for all of the new commander models",
"we should have themed music for each faction").

    python3 tools/ludo/asc_commanders.py portraits [ids]   two takes of a portrait each -> review/commanders_1230/
    python3 tools/ludo/asc_commanders.py ready [ids]       two takes of the whole figure, made from portrait take PICK
    python3 tools/ludo/asc_commanders.py music [ids]       two takes a theme -> review/faction_music_1230/
    python3 tools/ludo/asc_commanders.py redo [ids]        the changes he asked for on figures he kept (REDO)
    python3 tools/ludo/asc_commanders.py eleven [ids]      one ElevenLabs take a theme beside them, to compare
    python3 tools/ludo/asc_commanders.py batch             (re)write both batch.json files from what is on disk
    python3 tools/ludo/asc_commanders.py plan              what each step costs

Everything goes to a Review Table batch and nowhere else; the game wears a file only once Alex has accepted it and `apply` has
copied it to its target. Models (4 poses each) are made from a figure he marked Good, never before (base_gate.py's rule).
A file on disk is never made twice; delete it to roll again (its request id then needs a new V). Every charged call is a line
of the batch's COST.md. Keys: LUDO_API_KEY (in the cloud the proxy puts the real one in; any value will do).
"""
import base64
import concurrent.futures as cf
import io
import json
import os
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ludo  # noqa: E402
import asc_3d_factions as F  # noqa: E402
from asc_3d_free_holds import C_PORTRAIT  # noqa: E402

ROOT = ludo.ROOT
ART = "review/commanders_1230"
MUSIC = "review/faction_music_1230"
V = {"banneret": 2}  # id -> the version asked for (1 unless it says otherwise); a new one is a new job, and a new charge
TAKES = 2
PICK = {}  # id -> the portrait take its figure is made from (1 unless it says otherwise)

WAX = ("a pitch-black hollow face with one small lilac light deep inside, a short black wick on top of the hood burning with a "
       "small lilac flame, soot-black wrappings under the wax")

## style: the portrait whose hand it is drawn in. who/look: the portrait. stance: the whole figure.
COMMANDERS = {
    "banneret": dict(faction="kingdom", name="Banneret", style="kingdom/knight_captain",
        look="a young landed knight of the Aurel Crown, a confident freckled man of twenty-five with a strong jaw, short tousled "
             "sandy hair, sharp blue eyes under thick brows and a proud half smile, "
             "bareheaded, a plain steel breastplate and small shoulder plates over a quartered blue and white surcoat with thin "
             "gold trim, holding a lance upright with a small square white and blue banner on it beside his head",
        stance="his right hand holding the lance upright at arm's length with the small square banner at its top well above his "
               "head, his left hand resting on a small blue and white shield held out from his side, brown riding boots"),
    "lord_marshal": dict(faction="kingdom", name="Lord Marshal", style="kingdom/knight_captain",
        look="the Lord Marshal of the Aurel Crown, a broad heavy old man with a great white moustache, bushy brows and a weathered "
             "ruddy face, a wide blue officer's hat with a gold band and one white plume, a long royal blue greatcoat with a white "
             "fur collar and gold braid over a steel breastplate, a gold-capped marshal's baton in his raised hand, a leather "
             "map case on a strap across his chest",
        stance="his right hand holding the short gold-capped baton out to his side, his left hand holding a rolled map away from "
               "his body, the long blue greatcoat falling to his black boots, the leather map case on its strap"),
    "sunstone_magister": dict(faction="kingdom", name="Sunstone Magister", style="kingdom/adepts",
        look="a Sunstone Magister of the Aurel Crown, a stern dark-skinned man of fifty with a shaved head and a short silver "
             "beard, white and royal blue war robes with gold trim and one polished steel shoulder plate, a tall gold staff beside "
             "him topped with a large faceted golden sunstone that glows warmly on his face",
        stance="his right hand holding the tall gold staff upright at arm's length with the glowing sunstone well above his head, "
               "his left hand open and held out from his side with a small golden spark over the palm, bell-shaped white and "
               "blue robes to the floor"),
    "fang_sworn": dict(faction="beasts", name="Fang-Sworn", style="beasts/warchief",
        look="a Fang-Sworn champion of the Thornmane Clans, a young lean hyena-headed beastwoman with spotted tawny fur, a ragged "
             "dark mane, one torn ear and a wild toothy grin, a crimson war-paint handprint across her muzzle, a necklace of big "
             "fangs, a moss green scarf, a bone-toothed axe raised beside her head",
        stance="crouched a little and ready to spring, a bone-toothed hand axe in each hand held wide of her body, a moss green "
               "loincloth and bone-studded leather straps, bare clawed feet planted apart"),
    "packmother": dict(faction="beasts", name="Packmother", style="beasts/warchief",
        look="the Packmother of the Thornmane Clans, a huge old she-wolf beastwoman with thick silver-grey fur gone white at the "
             "muzzle, calm amber eyes, an old scar through one brow, a heavy mantle of brown fur and moss with small carved bone "
             "charms braided into her mane, crimson paint in two lines under her eyes, a great notched bone cleaver on her "
             "shoulder",
        stance="broad and steady, her right hand holding the great notched bone cleaver low and out from her side, her left hand "
               "open towards her pack, a heavy brown fur and moss mantle, a belt hung with drinking horns and small bones, "
               "large clawed feet"),
    "briar_seer": dict(faction="beasts", name="Briar-Seer", style="beasts/shamans",
        look="a Briar-Seer of the Thornmane Clans, a thin old goat-headed beastwoman with long curled horns wrapped in thorny "
             "briar and small white flowers, a long wispy cream beard, pale glowing green eyes, a shawl of moss and leaves, "
             "crimson paint dotted down her long nose, a crooked thornwood staff beside her holding a glowing red seed",
        stance="leaning forward a little, her right hand holding the crooked thornwood staff upright at arm's length with the "
               "glowing red seed above her head, her left hand pointing the way with a long finger, a long shawl of moss and "
               "leaves, cloven hooves"),
    "pallbearer": dict(faction="candlewake", name="Pallbearer", style="candlewake/lamplighter",
        look="a Pallbearer of the Candlewake, a stooped broad figure under a heavy ivory wax-stiff funeral cloth that drips from "
             "head and shoulders, " + WAX + ", a dark narrow wooden coffin lid with brass corners strapped upright on its back "
             "so it rises behind the head, a brass buckle at the chest",
        stance="stooped and patient, the dark coffin lid with brass corners strapped upright on its back and rising above the "
               "hood, a short thick brass club held low and out from its right side, its left hand held open, soot-black feet "
               "with wax cuffs"),
    "wick_trimmer": dict(faction="candlewake", name="Wick-Trimmer", style="candlewake/lamplighter",
        look="a Wick-Trimmer of the Candlewake, a very tall thin figure in a high-collared black coat lined with plum, its head and "
             "shoulders covered in dripping ivory wax with a row of five small lit candles along the shoulders burning lilac, "
             + WAX + ", an enormous pair of brass wick shears held open beside its face",
        stance="tall and careful, its right hand holding the enormous open brass wick shears upright at arm's length, its left "
               "hand cupped and held out from its side around a small lilac flame, the narrow black coat falling to soot-black "
               "feet, small lit candles along the shoulders"),
    "vigil_keeper": dict(faction="candlewake", name="Vigil-Keeper", style="candlewake/chandlers_apprentices",
        look="a Vigil-Keeper of the Candlewake, a solemn figure in ivory wax vestments that hang in long smooth folds like a "
             "priest's cope with a lilac stole and a brass clasp, " + WAX + ", holding up a single huge pillar candle as thick as "
             "an arm in a brass holder, its tall lilac flame lighting the folds",
        stance="upright and still, both hands holding the huge pillar candle in its brass holder out in front and to one side, "
               "the tall lilac flame above its head, long ivory wax vestments to the floor with a lilac stole, a brass hand bell "
               "at its belt"),
}

LOOP = "Steady level from the first bar to the last so that it can loop, instrumental."
THINK = "It plays on the strategy map while a player plans a turn, gentle enough to sit under long thinking."
WAR = "It plays while two armies clash, high energy from the first bar to the last."
THEMES = {
    "map_kingdom": dict(faction="kingdom", name="Aurel Crown: planning", secs=120,
        prompt="Noble, warm orchestral fantasy score for a sunlit kingdom of knights: a dignified French horn melody answered by "
               "strings, rolling harp, soft snare and timpani like a distant parade, the feel of a hymn and of banners in morning "
               "light, major key, about 88 bpm. " + THINK + " " + LOOP),
    "map_beasts": dict(faction="beasts", name="Thornmane Clans: planning", secs=120,
        prompt="Earthy tribal fantasy score for clans of beast-folk in deep forest: a breathy bone flute melody over slow frame "
               "drums and wooden clappers, a low throat-singing drone, jaw harp and plucked gut strings, wild, watchful and proud, "
               "minor pentatonic, about 84 bpm. " + THINK + " " + LOOP),
    "map_candlewake": dict(faction="candlewake", name="Candlewake: planning", secs=120,
        prompt="Hushed, eerie and tender chamber score for a procession of wax-covered dead who carry candles: a music-box celesta "
               "and glass harmonica melody in slow waltz time, a small wheezing chapel organ, one sorrowful viola, distant hand "
               "bells and a soft wordless choir, more mournful than frightening, minor key, about 76 bpm. " + THINK + " " + LOOP),
    "battle_kingdom": dict(faction="kingdom", name="Aurel Crown: battle", secs=90,
        prompt="Heroic orchestral battle score for a charge of knights: bold trumpet and French horn calls, galloping strings, "
               "marching snare drums and timpani, disciplined and gleaming, major key turning bravely through minor, about 126 "
               "bpm. " + WAR + " " + LOOP),
    "battle_beasts": dict(faction="beasts", name="Thornmane Clans: battle", secs=90,
        prompt="Savage tribal battle score for a warband of beast-folk: huge log drums and skin drums in a driving uneven beat, "
               "growling low horns, throat singing and shouted chants, a shrieking bone flute, scraped bone rattles, minor "
               "pentatonic, about 132 bpm. " + WAR + " " + LOOP),
    "battle_candlewake": dict(faction="candlewake", name="Candlewake: battle", secs=90,
        prompt="Relentless gothic battle score for a tide of candle-bearing dead: pounding chapel organ, tolling church bells on "
               "the beat, a wordless choir rising like a tide, frantic low strings in a fast dark waltz, music-box celesta running "
               "above it, minor key, about 138 bpm. " + WAR + " " + LOOP),
}
_lock = threading.Lock()


def cost(batch, item, endpoint, credits, before, after):
    path = os.path.join(ROOT, batch, "COST.md")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with _lock:
        new = not os.path.exists(path)
        with open(path, "a") as f:
            if new:
                f.write("# %s: Ludo credits\n\n| item | endpoint | credits | balance after | when |\n|---|---|---|---|---|\n" % os.path.basename(batch))
            f.write("| %s | %s | %.2f | %s | %s |\n" % (item, endpoint, credits, after, time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime())))


def fetch(url):
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


def call(batch, item, endpoint, body):
    job = ludo.run_job(endpoint, body, "asc-cmd1230-%s-v%d" % (item, V.get(item.rsplit("_", 1)[0], 1)))
    v = V.get(item.rsplit("_", 1)[0], 1)
    item += " (v%d)" % v if v > 1 else ""
    key = "| %s | %s |" % (item, endpoint)
    path = os.path.join(ROOT, batch, "COST.md")
    if not (os.path.exists(path) and key in open(path).read()):  # a repeated request returns the same job and is not charged again
        cost(batch, item, endpoint, job.get("credits_charged") or 0, None, ludo.account().get("available"))
    return [fetch(u) for u in ludo.result_urls(job["result"])]


INDIGO = ((36, 34, 58), (52, 50, 82))  # the shipped portraits' background, top and foot


def _img(data, grey=False):
    """The picture on its class's background: Ludo hands figures back cut out, so a plain convert shows what lay under them."""
    from PIL import Image
    im = Image.open(io.BytesIO(data)).convert("RGBA")
    if im.getextrema()[3][0] == 255:
        return im.convert("RGB")
    if grey:
        back = Image.new("RGBA", im.size, (214, 214, 214, 255))
    else:
        back = Image.new("RGBA", (1, im.height))
        for y in range(im.height):
            f = y / im.height
            back.putpixel((0, y), tuple(round(a + (b - a) * f) for a, b in zip(*INDIGO)) + (255,))
        back = back.resize(im.size)
    return Image.alpha_composite(back, im).convert("RGB")


def crop34(im):
    """The shipped portrait: 3:4, 384 by 512, the middle of the picture and the top of it when it is too tall."""
    from PIL import Image
    w, h = im.size
    if w * 4 > h * 3:
        nw = h * 3 // 4
        im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    else:
        im = im.crop((0, 0, w, w * 4 // 3))
    return im.resize((384, 512), Image.LANCZOS)


def take(cid, kind, k):
    return "%s/%s/%s_%s_t%d.webp" % (ART, COMMANDERS[cid]["faction"], cid, kind, k)


def portrait(cid):
    c = COMMANDERS[cid]
    outs = [os.path.join(ROOT, take(cid, "portrait", k)) for k in range(1, TAKES + 1)]
    if all(map(os.path.exists, outs)):
        return
    prompt = "%s Subject: %s." % (C_PORTRAIT, c["look"])
    F.check_prompt(prompt)
    got = call(ART, cid + "_portrait", "/assets/image/style", {
        "style_image": ludo.local_image("assets/portraits/%s.webp" % c["style"]), "prompt": prompt, "image_type": "portrait",
        "n": TAKES, "augment_prompt": False})
    os.makedirs(os.path.dirname(outs[0]), exist_ok=True)
    for path, data in zip(outs, got):
        im = _img(data)
        im.save(path.replace(".webp", "_whole.webp"), quality=90)
        crop34(im).save(path, quality=90)
    print(cid, "portrait", len(got), im.size, flush=True)


def ready(cid):
    from PIL import Image
    c = COMMANDERS[cid]
    outs = [os.path.join(ROOT, take(cid, "ready", k)) for k in range(1, TAKES + 1)]
    if all(map(os.path.exists, outs)):
        return
    src = _img(open(os.path.join(ROOT, take(cid, "portrait", PICK.get(cid, 1)).replace(".webp", "_whole.webp")), "rb").read())
    src.thumbnail((640, 640))
    canvas = Image.new("RGB", (1024, 1024), (214, 214, 214))
    canvas.paste(src, ((1024 - src.width) // 2, 60))
    buf = io.BytesIO()
    canvas.save(buf, "PNG")
    prompt = ("%s Subject: the same person as in the portrait in this picture, %s, with the same face, clothes and colours and the "
              "same thick clean dark outline, now shown as a whole figure from head to feet, %s. Replace the whole canvas with "
              "the full-figure picture." % (F.C_MODEL, c["look"], c["stance"]))
    F.check_prompt(prompt)
    got = call(ART, cid + "_ready", "/assets/image/edit", {
        "image": "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode(), "prompt": prompt, "image_type": "asset",
        "n": TAKES, "augment_prompt": False})
    for path, data in zip(outs, got):
        im = _img(data, grey=True)
        im.thumbnail((1024, 1024))
        im.save(path, quality=90)
    print(cid, "ready", len(got), im.size, flush=True)


## Changes he asked for on figures he kept: an edit of that take, judged as an item of its own.
REDO = {
    "wick_trimmer_shoulder_a": dict(cid="wick_trimmer", of=1, name="Wick-Trimmer: shears on the shoulder, from take 1"),
    "wick_trimmer_shoulder_b": dict(cid="wick_trimmer", of=2, name="Wick-Trimmer: shears on the shoulder, from take 2"),
    "fang_sworn_clean": dict(cid="fang_sworn", of=2, name="Fang-Sworn: without the axe behind the head", change="Remove the extra axe that floats behind and beside "
        "the head, so that only the mane and the ear are there. The two axes in the hands stay exactly as they are"),
}
SHOULDER = ("The figure now carries the same huge brass wick shears resting over one shoulder, as a woodsman carries an axe: one hand closed around both ring "
            "handles in front of the chest, the closed blades lying back over the shoulder and pointing up and behind. The other arm hangs relaxed, a little "
            "away from the body, its hand empty. There is only one pair of shears")


def redo(rid):
    r = REDO[rid]
    outs = [os.path.join(ROOT, ART, COMMANDERS[r["cid"]]["faction"], "%s_t%d.webp" % (rid, k)) for k in range(1, TAKES + 1)]
    if all(map(os.path.exists, outs)):
        return
    from PIL import Image
    buf = io.BytesIO()
    Image.open(os.path.join(ROOT, take(r["cid"], "ready", r["of"]))).convert("RGB").save(buf, "PNG")
    prompt = ("The same figure exactly as drawn. %s. Everything else is unchanged: same face, same clothes, same colours, same outline style, three-quarter view "
              "from slightly above, the whole figure with wide empty margin on every side, plain flat light grey background." % r.get("change", SHOULDER))
    F.check_prompt(prompt)
    got = call(ART, rid + "_edit", "/assets/image/edit", {"image": "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode(), "prompt": prompt,
        "image_type": "asset", "n": TAKES, "augment_prompt": False})
    for path, data in zip(outs, got):
        im = _img(data, grey=True)
        im.thumbnail((1024, 1024))
        im.save(path, quality=90)
    print(rid, len(got), flush=True)


def theme(tid_k):
    tid, k = tid_k
    out = os.path.join(ROOT, MUSIC, "%s_t%d.mp3" % (tid, k))
    if os.path.exists(out):
        return
    t = THEMES[tid]
    data = call(MUSIC, "%s_t%d" % (tid, k), "/audio/music", {"description": t["prompt"], "duration": t["secs"], "augment_prompt": False})[0]
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".mp3") as raw:
        raw.write(data)
        raw.flush()
        # levelled as audio.json asks: music at -16 LUFS, peaks at -1 dB
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raw.name, "-af", "loudnorm=I=-16:TP=-1:LRA=11", "-ar", "44100", "-b:a", "192k", out], check=True)
    print(tid, k, len(data), flush=True)


def eleven(tid):
    """One take of a theme from ElevenLabs Music, the same words and length, to compare (Alex, 12-30): <theme>_eleven.mp3."""
    out = os.path.join(ROOT, MUSIC, "%s_eleven.mp3" % tid)
    if os.path.exists(out):
        return
    t = THEMES[tid]
    req = urllib.request.Request("https://api.elevenlabs.io/v1/music?output_format=mp3_44100_192", method="POST",
        data=json.dumps({"prompt": t["prompt"], "music_length_ms": t["secs"] * 1000, 
            "force_instrumental": not any(w in t["prompt"] for w in ("choir", "chants"))}).encode(),
        headers={"Content-Type": "application/json", "xi-api-key": os.environ.get("ELEVENLABS_API_KEY", "proxied")})
    try:
        data = urllib.request.urlopen(req, timeout=420).read()
    except urllib.error.HTTPError as e:
        raise RuntimeError("%s: %s %s" % (tid, e.code, e.read()[:400]))
    with tempfile.NamedTemporaryFile(suffix=".mp3") as raw:
        raw.write(data)
        raw.flush()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raw.name, "-af", "loudnorm=I=-16:TP=-1:LRA=11", "-ar", "44100", "-b:a", "192k", out], check=True)
    print(tid, "eleven", len(data), flush=True)


def batch():
    def write(where, title, items):
        with open(os.path.join(ROOT, where, "batch.json"), "w") as f:
            json.dump({"batch": os.path.basename(where), "title": title, "items": items}, f, indent=1)
            f.write("\n")
    items = []
    for cid, c in COMMANDERS.items():
        for kind, label, target, why in [
            ("portrait", "portrait", "assets/portraits/%s/%s.webp" % (c["faction"], cid), "The hire list, the army card and the Codex wear it. Now: its people's usual commander or mage."),
            ("ready", "whole figure", "assets/_concept/%s/%s_ready.webp" % (c["faction"], cid), "What the 3D model and its four poses are made from. No model is made until this is accepted.")]:
            files = [take(cid, kind, k) for k in range(1, TAKES + 1) if os.path.exists(os.path.join(ROOT, take(cid, kind, k)))]
            if not files:
                continue
            rel = [os.path.relpath(p, ART) for p in files]
            items.append({"id": "%s_%s" % (cid, kind), "kind": "image", "label": "%s: %s" % (c["name"], label), "file": rel[0],
                "group": c["faction"], "text": c["look"], "takes": [{"file": r, "label": "take %d" % (i + 2)} for i, r in enumerate(rel[1:])],
                "target": target, "meta": {"context": why, "status": "candidate"}})
    for rid, r in REDO.items():
        f = COMMANDERS[r["cid"]]["faction"]
        rel = ["%s/%s_t%d.webp" % (f, rid, k) for k in range(1, TAKES + 1) if os.path.exists(os.path.join(ROOT, ART, f, "%s_t%d.webp" % (rid, k)))]
        if rel:
            items.append({"id": rid, "kind": "image", "label": r["name"], "file": rel[0], "group": f, "text": r.get("change", SHOULDER),
                "takes": [{"file": x, "label": "take %d" % (i + 2)} for i, x in enumerate(rel[1:])], "target": "assets/_concept/%s/%s_ready%s.webp" % (f, r["cid"], "_b" if rid.endswith("_b") else ""),
                "meta": {"context": "The change you asked for on the figure you kept.", "status": "candidate"}})
    write(ART, "The hired commanders: portraits and whole figures", items)
    items = []
    for tid, t in THEMES.items():
        files = ["%s_t%d.mp3" % (tid, k) for k in range(1, TAKES + 1) if os.path.exists(os.path.join(ROOT, MUSIC, "%s_t%d.mp3" % (tid, k)))]
        labels = {f: "take %d (Ludo)" % (i + 1) for i, f in enumerate(files)}
        if os.path.exists(os.path.join(ROOT, MUSIC, "%s_eleven.mp3" % tid)):
            files.append("%s_eleven.mp3" % tid)
            labels[files[-1]] = "ElevenLabs"
        if files:
            items.append({"id": "music_" + tid, "kind": "music", "label": t["name"], "file": files[0], "group": t["faction"], "text": t["prompt"],
                "takes": [{"file": f, "label": labels[f]} for f in files[1:]], "target": "assets/audio/music/%s.mp3" % tid,
                "meta": {"context": "The game plays it once the file is in place (audio.json); until then its shared theme.", "status": "candidate"}})
    if items:
        write(MUSIC, "Each people's own music: planning and battle", items)


if __name__ == "__main__":
    step = sys.argv[1] if len(sys.argv) > 1 else "plan"
    ids = sys.argv[2:]
    if step == "plan":
        print("portraits %.1f, figures %.1f, music %.1f credits" % (len(COMMANDERS) * TAKES * .5, len(COMMANDERS) * TAKES * .5, len(THEMES) * TAKES * 3))
        sys.exit()
    if step != "batch":
        ludo.KEY = ludo.api_key()
        work = {"portraits": (portrait, ids or list(COMMANDERS)), "ready": (ready, ids or list(COMMANDERS)),
                "redo": (redo, ids or list(REDO)), "eleven": (eleven, ids or list(THEMES)),
                "music": (theme, [(t, k) for t in (ids or THEMES) for k in range(1, TAKES + 1)])}[step]
        bad = 0
        with cf.ThreadPoolExecutor(2 if step == "eleven" else 3) as ex:  # ElevenLabs allows two at a time on this plan
            for fut in [ex.submit(work[0], x) for x in work[1]]:
                try:
                    fut.result()
                except Exception as e:  # one failed job must not lose the others
                    bad += 1
                    print("FAILED", str(e)[:300], flush=True)
        print("done,", bad, "failed", flush=True)
    batch()
