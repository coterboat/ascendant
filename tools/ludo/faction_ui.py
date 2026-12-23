#!/usr/bin/env python3
"""12-22 faction looks: generate the raw interface art with Ludo (docs/cloud-run-1222-factionui.md).

    python3 tools/ludo/faction_ui.py [id ...]       # everything missing in the batch, or just these ids
    python3 tools/ludo/faction_ui.py --force id     # again, under a new request id

Reads tools/ludo/batches/asc-factionui-1222.json, writes assets/ui/skin/_src/<id>.<ext> and one ledger row per
charged call to assets/ui/skin/_src/ledger.json (prompt, endpoint, credits). The key is injected by the
environment's proxy; nothing here reads or prints one. One job in flight (the beta's limit per endpoint).
"""
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(__file__))
import ludo  # the transport: call(), run_job(), result_urls(), download(), ext_of()

ROOT = ludo.ROOT
BATCH = os.path.join(ROOT, "tools", "ludo", "batches", "asc-factionui-1222.json")
SRC = os.path.join(ROOT, "assets", "ui", "skin", "_src")
LEDGER = os.path.join(SRC, "ledger.json")


def main(argv):
    ludo.KEY = os.environ.get("LUDO_API_KEY") or "proxy-injected"
    force = "--force" in argv
    only = [a for a in argv if not a.startswith("--")]
    batch = json.load(open(BATCH))
    ledger = json.load(open(LEDGER)) if os.path.exists(LEDGER) else []
    for asset in batch["assets"]:
        aid = asset["id"]
        if only and aid not in only:
            continue
        have = [f for f in os.listdir(SRC) if f.split(".")[0] == aid]
        if have and not force:
            continue
        tries = sum(1 for row in ledger if row["id"] == aid and row["endpoint"] == "/assets/image")
        rid = "asc_fui1222_%s_v%d" % (aid, tries + 1)
        prompt = batch["blocks"][asset["block"]] + asset["prompt"]
        params = {"image_type": asset["type"], "prompt": prompt, "art_style": asset["art_style"],
                  "perspective": "Any perspective", "aspect_ratio": asset.get("aspect", "ar_1_1"), "n": 1, "augment_prompt": False}
        try:
            job = ludo.run_job("/assets/image", params, rid)
            url = ludo.result_urls(job["result"])[0]
            rows = [{"id": aid, "endpoint": "/assets/image", "request_id": rid, "credits": job.get("credits_charged") or 0,
                     "prompt": prompt, "when": time.strftime("%Y-%m-%d %H:%M")}]
            if asset.get("cutout"):
                ludo.download(url, os.path.join(SRC, aid + "_raw" + ludo.ext_of(url, ".png")))
                cut = ludo.run_job("/assets/image/remove-background", {"image": url, "crop": True, "creative_edit": False}, rid + "-cut")
                url = ludo.result_urls(cut["result"])[0]
                rows.append({"id": aid, "endpoint": "/assets/image/remove-background", "request_id": rid + "-cut",
                             "credits": cut.get("credits_charged") or 0, "prompt": "", "when": time.strftime("%Y-%m-%d %H:%M")})
            for f in have:
                os.remove(os.path.join(SRC, f))
            ludo.download(url, os.path.join(SRC, aid + ludo.ext_of(url, ".png")))
            ledger.extend(rows)
            json.dump(ledger, open(LEDGER, "w"), indent=1)
            ludo.log(aid, "ok", sum(r["credits"] for r in rows), "credits")
        except Exception as e:  # one failed asset never stops the rest
            ludo.log(aid, "FAILED", str(e)[:300])
    ludo.log("spent so far:", sum(r["credits"] for r in ledger), "credits")


if __name__ == "__main__":
    main(sys.argv[1:])
