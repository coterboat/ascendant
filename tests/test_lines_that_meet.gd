extends "res://tests/test_case.gd"
## "Lines that meet" (owner-approved 2026-12-10; newcomer round 4: "two blobs, nothing touching"): in the 3D battle playback the armies
## march into contact in round 1, the lines stay in contact through the rounds, and the losers turn and run at the break.
##   * THE FENCE: the playback stages the resolved result and never contradicts it. For 50 seeded battles fought by the real rules,
##     the staged winner and the staged losses and survivors per side (BattleStaging.outcome, and the stage's own figures at the end)
##     equal what the rules resolved (the report: its winner, each side's fighters lost and left);
##   * the approach: the front ranks start apart and meet, the places move into contact by `close`, the march ends as round 1's
##     attacks begin, the playback is no longer than the schedule was;
##   * the break: a losing side's figures still standing when the battle ends turn and run (no longer fade where they stood);
##   * battles at walls stand as before (ladders and rams are a later job); a battle of three sides closes less;
##   * reduced motion: no march, the lines simply stand in contact.

const Fx := preload("res://tests/battle_playback_fixtures.gd")
const ThreeFx := preload("res://tests/three_side_fixtures.gd")
const Watch := preload("res://ui/battle/battle_watch.gd")
const Balance := preload("res://tools/balance/balance.gd")
const Staging := preload("res://world3d/battle_staging.gd")
const Figures := preload("res://world3d/battle_figures.gd")
const Formation := preload("res://world3d/battle_formation.gd")
const CROWN := "kingdom"
const CLANS := "beasts"
const SEEDS := 50
const STEP := 1.0 / 60.0


## Battle `sd` of the harness: a matchup and ground from Balance, fought with recording on. {"log", "report", "winner" (faction)}.
func _seeded(sd: int, cases: Array) -> Dictionary:
	var c: Array = cases[sd % cases.size()]
	var state: GameState = c[0]
	var crown := Balance.army(state, CROWN, c[1], "kingdom-1")
	var clans := Balance.army(state, CLANS, c[2], "beasts-2")
	var g: Dictionary = c[3]
	var province := state.find_province(g.province)
	crown.location = province.id
	clans.location = province.id
	var sides := [{"faction": CLANS, "armies": [clans]}, {"faction": CROWN, "armies": [crown]}]
	if c[4]:
		for side in sides:
			var ra := Balance.ruler_army(state, side.faction, side.faction + "-9")
			ra.location = province.id
			side.armies.append(ra)
	var ctx := {"kind": "province", "defender": g.defender, "province": province, "province_ids": [province.id], "state": state}
	var r := AutoBattleResolver.fight(sides, ctx, SeededRNG.new(sd * 7919 + 13), true)
	return {"log": r.get("log", {}), "report": r.result.report, "winner": String(r.result.winner)}


func _cases() -> Array:
	var cases := []
	var plain := Balance.new_state()
	for m in Balance.matchups(plain):
		for key in ["open", "forest_crown", "hills_crown", "fort_clans"]:
			cases.append([plain, m.crown, m.clans, Balance.ground(key), false])
	var ruled := Balance.new_state_presets({CROWN: "warrior_king", CLANS: "clan_moot"})
	assert_true(ruled != null, "the ruler state sets up")
	if ruled != null:
		for m in Balance.matchups(ruled).slice(0, 3):
			cases.append([ruled, m.crown, m.clans, Balance.ground("open"), true])
	return cases


## The report's side for faction `fid`.
static func _report_side(report: Dictionary, fid: String) -> Dictionary:
	for sr in report.sides:
		if String(sr.faction) == fid:
			return sr
	return {}


## The stage's figures by side at the end: [{"stand", "fallen", "gone"}] (fighters only, not the colour party).
static func _figure_counts(s: BattleStage3D, sides: int) -> Array:
	var out := []
	for si in sides:
		out.append({"stand": 0, "fallen": 0, "gone": 0})
	for i in s.figures.n_fighters:
		var f: Dictionary = s.figures.figs[i]
		var n: int = (f["members"] as Array).size() if not (f["members"] as Array).is_empty() else 1
		out[int(f["side"])][String(f["hold"])] += n
	return out


func _play_out(s: BattleStage3D, speed: int) -> void:
	s.player.set_speed(speed)
	s.player.play()
	var frames := 0
	while not s.player.is_finished() and frames < 100000:
		s.tick(STEP)
		frames += 1
	for k in 120:
		s.tick(STEP)


# --- the fence -----------------------------------------------------------------------------------------

func test_for_50_seeds_the_staged_result_is_the_resolved_one() -> void:
	var cases := _cases()
	var s := BattleStage3D.new()
	var played := 0
	var ran := 0
	for sd in range(1, SEEDS + 1):
		var b := _seeded(sd, cases)
		var lg: Dictionary = b.log
		var rep: Dictionary = b.report
		var what := "seed %d" % sd
		assert_false(lg.is_empty(), "%s: the battle is recorded" % what)
		if lg.is_empty():
			continue
		var out := Staging.outcome(lg)
		var nsides: int = lg.sides.size()
		assert_eq(String(lg.sides[int(out.winner)].faction), b.winner, "%s: the staged winner is the resolved winner" % what)
		for si in nsides:
			var fid := String(lg.sides[si].faction)
			var sr := _report_side(rep, fid)
			var st: Dictionary = out.sides[si]
			assert_eq(int(st.start), int(sr.fighters_start), "%s, %s: every fighter is staged" % [what, fid])
			assert_eq(int(st.fell), int(sr.fighters_lost), "%s, %s: the staged losses are the resolved losses" % [what, fid])
			assert_eq(int(st.stood) + int(st.ran), int(sr.fighters_start) - int(sr.fighters_lost), "%s, %s: and the survivors" % [what, fid])
			if fid == b.winner:
				assert_eq(int(st.ran), 0, "%s: none of the winner's survivors runs" % what)
			else:
				assert_eq(int(st.stood), 0, "%s: every survivor of a loser runs" % what)
				ran += int(st.ran)
		# The stage itself, at the end: its figures stand, lie and are gone as staged (played through for the first ten, skipped after).
		assert_eq(s.show_battle(lg, rep), "", "%s plays on the stage" % what)
		if sd <= 10:
			_play_out(s, 4)
			played += 1
		else:
			s.player.skip_to_end()
			s.tick(STEP)
		var counts := _figure_counts(s, nsides)
		for si in nsides:
			var st2: Dictionary = out.sides[si]
			assert_eq(int(counts[si].fallen), int(st2.fell), "%s, side %d: the stage's fallen are the resolved losses" % [what, si])
			assert_eq(int(counts[si].stand), int(st2.stood), "%s, side %d: the stage's standing are the winner's survivors" % [what, si])
			assert_eq(int(counts[si].gone), int(st2.ran), "%s, side %d: the stage's runners are the loser's survivors" % [what, si])
		assert_true(s.end_card.visible, "%s: the result card" % what)
		if not get_failures().is_empty():
			break
	assert_eq(played, 10, "ten of them played through beat by beat")
	assert_true(ran > 0, "some losers survived to run (%d)" % ran)
	s.free()


# --- the approach --------------------------------------------------------------------------------------

## The gap between the two sides' foremost figures along the axis, figure centres, at clock time `now`.
static func _front_gap(s: BattleStage3D, now: float) -> float:
	var axis: Vector2 = s.plan["axis"]
	var site: Vector2 = s.plan["site"]
	var near := int(s.plan["near"])
	var near_max := -INF
	var far_min := INF
	for i in s.figures.n_fighters:
		var f: Dictionary = s.figures.figs[i]
		var d: float = ((s.figures.pose_at(i, now)["pos"] as Vector2) - site).dot(axis)
		if int(f["side"]) == near:
			near_max = maxf(near_max, d)
		else:
			far_min = minf(far_min, d)
	return far_min - near_max


func test_the_front_ranks_march_into_contact_in_round_one() -> void:
	var s := BattleStage3D.new()
	for name in ["king_falls_wins", "starting_plains", "round_cap_defender", "skirmish"]:
		var fx := Fx.battle(name)
		assert_eq(s.show_battle(fx.log, fx.report), "", "%s plays" % name)
		var ap: Dictionary = s.approach
		assert_true(bool(ap.on), "%s: the lines meet" % name)
		assert_eq(float(ap.dur), BattlePlayer.DEPLOY + BattlePlayer.BANNER, "%s: the march fills the deploy and round 1's banner" % name)
		var first_attack := INF
		for bt in s.player.beats():
			if String(bt.kind) == "attack_started":
				first_attack = minf(first_attack, float(bt.t))
		assert_true(float(ap.dur) <= first_attack + 0.0001, "%s: they arrive as round 1's first blow starts" % name)
		var placed := Formation.FRONT_GAP + 0.0
		var start := _front_gap(s, 0.0)
		var met := _front_gap(s, float(ap.dur))
		assert_true(start - met > 2.0 * (float(ap.close) + float(ap.back)) - 0.01, "%s: they march %.1f closer (%.1f to %.1f)" % [name, 2.0 * (float(ap.close) + float(ap.back)), start, met])
		assert_true(met < placed, "%s: closer than the formation stood them" % name)
		# Every figure's place is its formation slot moved into contact, along its side's facing.
		for i in s.figures.n_fighters:
			var f: Dictionary = s.figures.figs[i]
			var slot: Dictionary = s.plan.slots[int(f["fid"])]
			var fwd: Vector2 = Staging.forward(s.plan, int(f["side"]))
			assert_true(((f["home"] as Vector2) - (slot.pos as Vector2)).dot(fwd) > float(ap.close) - 0.01, "%s: fighter %d stands in contact" % [name, i])
		# Mid-march they are marching.
		var mid: Dictionary = s.figures.pose_at(0, float(ap.dur) * 0.5)
		assert_eq(String(mid["pose"]), "march", "%s: they march to the line" % name)
		# The playback is exactly as long as the schedule: the march fits inside it.
		assert_eq(s.player.duration(), BattlePlayer.new(fx.log, fx.report).duration(), "%s: no longer than before" % name)
		# Seeking back into the march stands them where the march has them.
		s.player.seek_time(float(ap.dur) * 0.5)
		s.tick(0.0)
		var kinds := (s.figures.figs[0]["motions"] as Array).map(func(m): return String(m["kind"]))
		assert_true(kinds.has("approach"), "%s: sought into the march, it goes on (%s)" % [name, str(kinds)])
	s.free()


func test_the_losers_turn_and_run_when_the_battle_ends() -> void:
	var s := BattleStage3D.new()
	var seen := 0
	for name in Fx.names():
		var fx := Fx.battle(name)
		var out := Staging.outcome(fx.log)
		var fin := BattleTimeline.build(fx.log).final_state()
		var runners := []  # a loser's fighters still standing at the end: they did not flee
		for fid in out.fighters.size():
			if String(out.fighters[fid]) == "ran" and not bool(fin.fighters[fid].fled):
				runners.append(fid)
		if runners.is_empty():
			continue
		assert_eq(s.show_battle(fx.log, fx.report), "", "%s plays" % name)
		var aftermath := {}
		for bt in s.player.beats():
			if String(bt.kind) == "aftermath":
				aftermath = bt
		assert_false(aftermath.is_empty(), "%s: an aftermath beat" % name)
		s.player.seek_beat(int(aftermath.i))
		s.player.play()
		s.tick(0.0001)
		s.player.pause()
		var now := float(aftermath.t)
		for fid in runners:
			var i: int = s.figures.index_of(int(fid))
			var f: Dictionary = s.figures.figs[i]
			assert_eq(String(f["hold"]), "gone", "%s: fighter %d leaves the field" % [name, fid])
			var kinds := (f["motions"] as Array).map(func(m): return String(m["kind"]))
			assert_true(kinds.has("rout") and not kinds.has("fade"), "%s: fighter %d runs, it doesn't fade (%s)" % [name, fid, str(kinds)])
			var p: Dictionary = s.figures.pose_at(i, now + BattlePlayer.ROUT * 0.4)
			var heading := Vector2(-sin(float(p["yaw"])), -cos(float(p["yaw"])))
			assert_true(heading.dot(Staging.forward(s.plan, int(f["side"]))) < 0.0, "%s: fighter %d turned its back on the enemy" % [name, fid])
			assert_true(bool(p["shown"]), "%s: and is seen running" % name)
		seen += 1
	assert_true(seen > 0, "some fixture ends with losers still standing")
	s.free()


func test_walls_three_sides_and_reduced_motion() -> void:
	var storm := Watch.load_fixture("newcomer4_storm")
	assert_false(storm.is_empty(), "the storm fixture loads")
	var s := BattleStage3D.new()
	assert_eq(s.show_battle(storm.log, storm.report), "", "a storm plays")
	assert_false(bool(s.approach.get("on", false)), "a battle at walls stands as its walls put it (ladders and rams are a later job)")
	for i in s.figures.n_fighters:
		assert_false(s.figures.figs[i].has("from"), "nobody marches in from behind at the walls")
	var three := ThreeFx.battle(ThreeFx.names()[0])
	assert_eq(s.show_battle(three.log, three.report), "", "a battle of three sides plays")
	if bool(s.approach.get("on", false)):
		assert_true(float(s.approach.close) <= float(s.plan.get("gap", 0.0)) * Staging.MANY_SHARE + 0.001, "three sides close less")
	s.free()
	var calm := BattleStage3D.new()
	calm.reduced_motion = true
	var fx := Fx.battle("king_falls_wins")
	assert_eq(calm.show_battle(fx.log, fx.report), "")
	assert_true(bool(calm.approach.on), "with reduced motion the lines still stand in contact")
	for i in calm.figures.n_fighters:
		var p: Dictionary = calm.figures.pose_at(i, 0.5)
		assert_true((p["pos"] as Vector2).distance_to(calm.figures.figs[i]["home"]) < 0.001, "but nobody marches: fighter %d stands in its place" % i)
	calm.free()


func test_the_staging_never_decides_anything() -> void:
	var text := FileAccess.get_file_as_string("res://world3d/battle_staging.gd")
	for banned in ["RandomNumberGenerator", "SeededRNG", "randf", "randi", "TurnResolver.", "AutoBattleResolver", ".fight(", "seed("]:
		assert_false(text.contains(banned), "the staging never uses %s" % banned)
	assert_true(RulesCodex.text("battle_formation").contains("march into contact"), "the codex explains the march")
