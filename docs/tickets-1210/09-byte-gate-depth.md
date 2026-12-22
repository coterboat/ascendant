# The byte gate replays 3 turns and went stale unseen

**What a player sees:** nothing; a guard for developers.

**Evidence:** run log 12-09: 12 magic games in `tests/fixtures/cw0_legacy_digests.json` no longer matched from turn 4-7 on `next`
(work after its recording moved them), and the suite replays only 3 turns, so nobody saw it. Re-recorded in this run with proof.

**Suggested fix:** run the full `tools/cw0_gate.gd` in CI (a nightly job is enough), or raise `PLAYED_TURNS` in the test to cover
the turns where magic games diverge.

playtest: none (CI only).

**Done (12-17):** `tests/test_cw0_byte_gate.gd` replays 8 turns of every game by default (was 3), and all 12 with the slow probes on.
Measured on the build box with a second suite running: about 8 s a turn for the 72 games (3 turns 23 s, 8 turns 61 s, 12 turns 99 s).
There is no test job in CI (`.github/workflows/main-push.yml` only wakes the director), so no workflow was added. The line for a
nightly job, which exits 1 on any mismatch and names the first turn that differs:

    godot --headless --path . -s tools/cw0_gate.gd

or, through the runner: `godot --headless --path . -s tests/runner.gd -- --only=test_cw0_byte_gate --slow-probes`.

**Found while doing it: the fixture is stale again at full depth.** Two games with sieges differ from the fixture on main (b96837c):
`none_sieges_crown_first` from turn 10 and `magic_sieges_clans_first` on turn 12. Both match on 69d9ef7 and differ on 32ed9d9
(ticket 15's rule: an arriving army fights beside the garrison), so that commit moved them; the run log's "no two-seat record moved"
was read off the 3-turn replay. The fixture was left as it is: a re-record is the owner's call (the change was meant; the line would be
`FIXTURE_COMMIT=a40d43e godot --headless --path . -s tools/cw0_gate.gd -- --record --note "for ticket 15 (32ed9d9): ..."`). Until
then the default 8 turns pass and the full 12 fail on those two games. After a re-record, `PLAYED_TURNS` could go to 12 for about 30 s.

**Status 12-17 (tickets lane, branch claude/ascendant-tickets-1217):** done (3e9a281): the fixture is re-recorded (2 of 72 games moved with the 12-11 relief rule) and the suite replays all 12 recorded turns. The paragraph above that says the fixture was left as it is, and that 8 turns pass, is out of date.
