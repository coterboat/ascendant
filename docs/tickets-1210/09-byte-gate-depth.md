# The byte gate replays 3 turns and went stale unseen

**What a player sees:** nothing; a guard for developers.

**Evidence:** run log 12-09: 12 magic games in `tests/fixtures/cw0_legacy_digests.json` no longer matched from turn 4-7 on `next`
(work after its recording moved them), and the suite replays only 3 turns, so nobody saw it. Re-recorded in this run with proof.

**Suggested fix:** run the full `tools/cw0_gate.gd` in CI (a nightly job is enough), or raise `PLAYED_TURNS` in the test to cover
the turns where magic games diverge.

playtest: none (CI only).
