#!/usr/bin/env python3
"""Tests of the balance ledger: the line a row of games becomes, the append, and the reader. No game is played.
   python3 tools/balance/test_ledger.py        (tests/test_balance_ledger.gd runs it with the suite)"""
import io, json, os, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ledger, ledger_report

F = ["kingdom", "beasts", "candlewake"]
ORDERS = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]


def game(seed, winner, turns=20, traced=True):
    seats = [F[k] for k in ORDERS[(seed - 1) % 6]]
    g = {"seed": seed, "seats": seats, "winner": winner, "turns": turns, "finished": bool(winner), "draw": False, "by_land": True,
         "violations": 0, "errors": 0, "pace": "standard", "map": "noonfork",
         "fallen": [{"faction": "beasts", "turn": 9, "by": "kingdom"}] if seed % 2 else [],
         "conditions": {"pace": "standard", "land_win": True}}
    if traced:
        g["rows"] = [{f: {"land": 3 + (2 if f == (winner or "kingdom") and t >= 5 else 0), "income": 30 + t, "rival": 1 if t == 7 else 0, "hold": 0}
                      for f in F} for t in range(turns)]
    return g


def games(n=12, traced=True):
    return [game(s, F[s % 3] if s != 12 else "", traced=traced) for s in range(1, n + 1)]


CODE = {"commit": "abc", "code": "c0de", "data_version": "d", "branch": "test", "dirty": False}


class LedgerTest(unittest.TestCase):
    def setUp(self):
        self.path = os.path.join(tempfile.mkdtemp(), "ledger.jsonl")

    def line(self, gs=None, **kw):
        args = {"env": {"ASCENDANT_PACE": "standard"}, "tier": "smoke", "code": CODE, "when": "2026-12-23T10:00:00Z"}
        args.update(kw)
        return ledger.make_line(gs if gs is not None else games(), "noonfork", **args)

    def test_a_line_counts_what_the_rows_say(self):
        line = self.line()
        r = line["results"]
        self.assertEqual(line["v"], ledger.SCHEMA)
        self.assertEqual((r["games"], r["players"], r["decisive"], r["unfinished"]), (12, 3, 11, 1))
        self.assertEqual(sum(r["wins"].values()), 11)
        self.assertEqual(r["played"], {f: 12 for f in F})
        self.assertEqual(sum(r["wins_by_seat"].values()), 11)
        for f in F:
            self.assertEqual(sum(w for w, _n in r["faction_seat"][f].values()), r["wins"][f])
            self.assertEqual(sum(n for _w, n in r["faction_seat"][f].values()), 12, "every seat it sat in is counted")
        self.assertEqual(r["out_first"]["beasts"], 6)
        self.assertEqual(r["median_turns"], 20)
        self.assertEqual(r["decided"], 1, "the winner is never behind on land (level counts), so from turn 1")
        self.assertEqual(r["rival_battles"], 1.5, "three seats each in one battle on turn 8: counted as one and a half")
        self.assertEqual(r["leader12"]["games"], 11)
        self.assertEqual(r["leader12"]["wins"], 11.0)
        self.assertEqual(r["at10"]["games"], 12)
        self.assertEqual(line["seeds"], "1-12")
        self.assertEqual(line["seat_rotation"], "6 seat orders")
        self.assertEqual(line["conditions"]["pace"], "standard")
        self.assertEqual(line["conditions"]["land_win"], True)
        self.assertFalse(line["backfilled"])

    def test_what_a_recorder_did_not_write_is_null_not_a_guess(self):
        gs = games(traced=False)
        for g in gs:
            del g["fallen"], g["finished"]
        r = self.line(gs)["results"]
        for key in ("decided", "rival_battles", "quiet_last_third", "leader12", "at10", "at20", "out_first", "unfinished"):
            self.assertIsNone(r[key], key)
        self.assertEqual(sum(r["wins"].values()), 11, "the wins are still counted")
        self.assertEqual(ledger.make_line(gs, "", env=None, code=CODE)["env"], ledger.UNKNOWN)

    def test_append_only_adds_and_skips_a_row_already_there(self):
        first = self.line(fresh=12)
        self.assertTrue(ledger.append(first, self.path))
        before = open(self.path).read()
        self.assertFalse(ledger.append(self.line(fresh=0), self.path), "the same games on the same code, nothing played: no new line")
        self.assertEqual(open(self.path).read(), before)
        self.assertTrue(ledger.append(self.line(fresh=0, code=dict(CODE, code="other")), self.path), "another code is another line")
        self.assertTrue(ledger.append(self.line(fresh=0, code=dict(CODE, dirty=True)), self.path), "a dirty tree says so in its own line")
        self.assertTrue(open(self.path).read().startswith(before), "what was there is untouched")
        lines = ledger.read_ledger(self.path)
        self.assertEqual(len(lines), 3)
        self.assertEqual(lines[2]["dirty"], True)
        for raw in open(self.path):
            self.assertEqual(json.loads(raw)["v"], 1)
            self.assertNotIn("\n", raw[:-1])

    def test_the_reader_groups_counts_once_and_shows_the_range(self):
        ledger.append(self.line(fresh=12), self.path)
        ledger.append(self.line(fresh=0, code=dict(CODE, code="copy"), when="2026-12-24T10:00:00Z"), self.path)  # the same games again
        other = [dict(g, map="highnoon") for g in games(6)]
        ledger.append(ledger.make_line(other, "highnoon", env={"ASCENDANT_PACE": "quick"}, code=CODE, when="2026-12-24T11:00:00Z",
                                       source="backfill", fresh=6), self.path)
        lines = ledger.read_ledger(self.path)
        self.assertEqual(len(ledger_report.unique(lines)), 2, "the same set of games filed twice is counted once")
        self.assertEqual(ledger_report.unique(lines)[0]["code"], "c0de", "the earliest line of a set is the one kept")
        t = ledger_report.table(lines, "map")
        self.assertIn("| noonfork | 1 | 12 |", t)
        self.assertIn("| highnoon | 1 | 6 |", t)
        self.assertIn("33% of 12 (14-61)", t, "a share comes with its games and its 95% range")
        by_switch = ledger_report.table(lines, "ASCENDANT_PACE")
        self.assertIn("| quick | 1 | 6 |", by_switch)
        self.assertIn("| standard | 1 | 12 |", by_switch)
        self.assertIn("| 2026-12-23 | 1 | 12 |", ledger_report.table(lines, "day"))
        only = ledger_report.table(lines, "map", [("ASCENDANT_PACE", "quick")])
        self.assertNotIn("noonfork", only)
        self.assertEqual(ledger_report.field(lines[2], "officers"), ledger.UNKNOWN, "a backfilled line that records no such condition: unknown")
        self.assertEqual(ledger_report.field(lines[0], "officers"), "-", "a recorded line without it: the flag was off")
        out = io.StringIO()
        ledger_report.to_csv(lines, out)
        head = out.getvalue().splitlines()[0]
        self.assertIn("results.wins.kingdom", head)
        self.assertIn("env.ASCENDANT_PACE", head)
        self.assertEqual(len(out.getvalue().splitlines()), 4)

    def test_a_later_line_that_corrects_wins(self):
        ledger.append(self.line(fresh=12, code=dict(CODE, code="unknown")), self.path)
        fixed = ledger.make_line(games(), "highnoon", env={}, code=CODE, when="2026-12-25T10:00:00Z", note="corrects the map", fresh=12)
        ledger.append(fixed, self.path)
        lines = ledger.read_ledger(self.path)
        self.assertEqual(len(lines), 2, "nothing is rewritten")
        self.assertEqual([l["map"] for l in ledger_report.unique(lines)], ["highnoon"])

    def test_a_duel_report_becomes_a_line_a_pairing(self):
        text = """### The pair matrix (cwbal; design/CANDLEWAKE.md §9): every system on, independents on, presets pooled, seeds 1-30

| pair / seat order | games | decisive | win share | draws | unfinished | median decisive turns | C3 |
|---|---|---|---|---|---|---|---|
| **Aurel Crown - Thornmane Clans** (both orders) | 60 | 59 | Aurel Crown 51% | 0 | 1 | 22 | pass |
| Aurel Crown first, Thornmane Clans second | 30 | 29 | Aurel Crown 41% | 0 | 1 | 19 | |
| Thornmane Clans first, Aurel Crown second | 30 | 30 | Aurel Crown 60% | 0 | 0 | 23 | |
| **Thornmane Clans - Candlewake** (both orders) | 600 | 599 | Thornmane Clans 60% | 0 | 1 | 21.5 | MISS |
- **C3:** MISS. **Problems** (invariant violations, session and script errors): 0.
"""
        rows = ledger.duel_report_results(text)
        self.assertEqual([r[0] for r in rows], ["kingdom v beasts", "beasts v candlewake"])
        label, res, seeds, says = rows[0]
        self.assertEqual((seeds, says), ("1-30", "every system on, independents on, presets pooled"))
        self.assertEqual(res["wins"], {"kingdom": 30, "beasts": 29}, "41% of 29 is 12, 60% of 30 is 18")
        self.assertEqual(res["faction_seat"]["kingdom"], {"1": [12, 30], "2": [18, 30]}, "the seat split is kept")
        self.assertEqual(res["faction_seat"]["beasts"], {"1": [12, 30], "2": [17, 30]})
        self.assertEqual(res["wins_by_seat"], {"1": 24, "2": 35})
        self.assertEqual((res["players"], res["games"], res["decisive"], res["unfinished"], res["median_decisive_turns"]), (2, 60, 59, 1, 22.0))
        for key in ("median_turns", "decided", "rival_battles", "leader12", "at10", "problems"):
            self.assertIsNone(res[key], "a report does not hold %s" % key)
        vague = rows[1][1]
        self.assertEqual(vague["wins"], {"beasts": None, "candlewake": None}, "60% of 599 fits several counts: not guessed")
        self.assertEqual(vague["share_reported"], {"beasts": 60})
        line = ledger.report_line(label, res, seeds, says, ledger.UNKNOWN, ledger.UNKNOWN, CODE, "2026-12-23T00:00:00Z", {"path": "x.md"})
        self.assertTrue(line["from_report"] and line["backfilled"])
        self.assertEqual(line["conditions"]["report_says"], says)
        ledger.append(line, self.path)
        ledger.append(ledger.report_line(rows[1][0], vague, seeds, says, "isle", ledger.UNKNOWN, CODE, "2026-12-23T00:00:00Z", {"path": "x.md"}), self.path)
        t = ledger_report.table(ledger.read_ledger(self.path), "players")
        self.assertIn("| 2 | 2 | 660 | 50% of 60 (38-62) | 48% of 60 (36-61) | - |", t, "the vague pairing adds games but no share")

    def test_wilson(self):
        lo, hi = ledger.wilson(10, 30)
        self.assertAlmostEqual(lo, 0.192, 2)
        self.assertAlmostEqual(hi, 0.512, 2)


class FolderNames(unittest.TestCase):
    def test_a_cache_folder_has_a_name_windows_can_hold(self):
        import check
        slug = check.rules_slug("ASCENDANT_LIVELIHOODS=1:2:10:4:-2,0,1,2,3 ASCENDANT_PACE=standard")
        self.assertEqual(slug, "livelihoods-1.2.10.4.-2,0,1,2,3_pace-standard")
        self.assertEqual(check.rules_slug("ASCENDANT_PACE=standard"), "pace-standard")
        long = [check.rules_slug("ASCENDANT_LIVELIHOODS=" + "1:" * 90 + end) for end in ("5", "6")]
        self.assertTrue(all(len(s) <= check.SLUG_MOST for s in long) and long[0] != long[1], "short enough, and still one folder a rule")


if __name__ == "__main__":
    unittest.main(verbosity=1)
