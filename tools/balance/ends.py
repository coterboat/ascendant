"""Who won each game of a balance run, who fell to whom, and the land each people held every 8 turns.

    python3 tools/balance/ends.py balance-cache/<code hash> [part of the rules folder's name, e.g. procession_wax]

Each line: map, seed, winner (None at the turn cap), last turn, how it was won, [(by, who fell, turn)], then Crown/Clans/Candlewake land.
"""
import glob, gzip, json, sys

for f in sorted(glob.glob("%s/*%s*/*.gz" % (sys.argv[1].rstrip("/"), sys.argv[2] if len(sys.argv) > 2 else ""))):
    for line in gzip.open(f, "rt"):
        r = json.loads(line)
        land = " ".join("/".join(str(x[k]["land"]) for k in ("kingdom", "beasts", "candlewake")) for x in r["rows"][7::8])
        print(f.split("/")[-1].split(".")[0], r["seed"], r["winner"], r["turns"], "land" if r["by_land"] else "capital",
            [(x["by"][:4], x["faction"][:4], x["turn"]) for x in r["fallen"]], land)
