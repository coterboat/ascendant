extends "res://tests/test_case.gd"
## cwbal (design/CANDLEWAKE.md §9; the bar "the Candlewake are a core faction", line 4): the pair-keyed matrix
## (tools/autoplay/pair_matrix.gd) judges bands C3 and W5 from its games, and on a fixed seed set the three pairs hold C3 (40-60% of
## the decisive games, both seat orders pooled) and the Candlewake pairs hold W5 (median decisive game 10-16 turns).
##
## The seed set is the matrix's own, seeds 1-30 (180 games): a smaller set can't hold a 40-60% band, since 20 games a pair swing
## it by about 11 points either way (seeds 1-10 put the untouched Crown-Clans pair at 63%). Playing it takes about an hour in one
## process (every system on, the computer in both seats: 8-25 s a game), so it runs only with `-- --balance` (or
## ASCENDANT_BALANCE=1), the way wall-clock checks wait for `--perf`. Without the flag the judging and one short Candlewake game's
## log still run and are checked, and the test notes "balance skipped".

const PairMatrix := preload("res://tools/autoplay/pair_matrix.gd")
const BALANCE_FLAG := "--balance"
const BALANCE_ENV := "ASCENDANT_BALANCE"
## The fixed seeds the balance check plays in every cell (6 cells: 3 pairs, both seat orders).
const SEEDS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30]


static func balance_enabled() -> bool:
	if OS.get_cmdline_user_args().has(BALANCE_FLAG):
		return true
	return not ["", "0", "false", "no"].has(OS.get_environment(BALANCE_ENV).strip_edges().to_lower())


## A slim game. The Candlewake's build defaults to a Half-Death preset (its ruler has Harvest); `harvested` its Harvest that game.
func _game(cell: String, seed: int, winner: String, turns: int, flames: Array = [], guttered: int = 0, build: String = "harvest_moot",
		harvested: int = 2) -> Dictionary:
	var seats := cell.split(">")
	var key := [String(seats[0]), String(seats[1])]
	var pair := ""
	for p in PairMatrix.pairs():
		if key.has(p[0]) and key.has(p[1]):
			pair = "%s|%s" % p
	var wick := {}
	if key.has("candlewake"):
		wick["candlewake"] = {"battle_flames": flames, "guttered": guttered, "cap_over": 0, "cap_max": 0.3, "start_regulars": 4,
			"recruited": 14 - harvested, "harvested": harvested, "risen": 2, "wake_at_12": 3, "wake_cost": 5, "income": 100}
	return {"cell": cell, "pair": pair, "seed": seed, "seats": key, "finished": not winner.is_empty(), "draw": winner == "draw",
		"winner": "" if winner == "draw" else winner, "turns": turns,
		"builds": {"candlewake": build} if key.has("candlewake") else {}, "problems": 0, "wick": wick}


func test_the_matrix_plays_every_pair_in_both_seat_orders() -> void:
	var ids := PairMatrix.plan().map(func(c): return String(c.id))
	assert_eq(ids.size(), 6, "three pairs, two seat orders each")
	for want in ["kingdom>beasts", "beasts>kingdom", "kingdom>candlewake", "candlewake>kingdom", "beasts>candlewake", "candlewake>beasts"]:
		assert_true(ids.has(want), "the matrix plays %s" % want)
	assert_true(PairMatrix.SYSTEMS.independents, "independents on (the balance contract)")


func test_c3_and_w5_are_judged_from_decisive_games() -> void:
	var rs := []
	# Crown-Clans: 5 of 10 decisive to the Crown, one draw and one unfinished game that count for neither side.
	for i in 5:
		rs.append(_game("kingdom>beasts", i, "kingdom" if i < 3 else "beasts", 14))
		rs.append(_game("beasts>kingdom", i, "kingdom" if i < 2 else "beasts", 14))
	rs.append(_game("kingdom>beasts", 9, "draw", 20))
	rs.append(_game("beasts>kingdom", 9, "", 60))
	# Crown-Candlewake: the Candlewake win 7 of 10 (C3 misses); their games run 12-20 turns (median 14.5).
	for i in 5:
		rs.append(_game("kingdom>candlewake", i, "candlewake" if i < 4 else "kingdom", 12 + i, [1, 2, 2], 1 if i == 0 else 0))
		rs.append(_game("candlewake>kingdom", i, "candlewake" if i < 3 else "kingdom", 12 + 2 * i, [2, 2]))
	var j := PairMatrix.judge(rs)
	assert_eq(int(j.pairs["kingdom|beasts"].decisive), 10, "a draw and an unfinished game are not decisive")
	assert_eq(int(j.pairs["kingdom|beasts"].draws), 1)
	assert_eq(int(j.pairs["kingdom|beasts"].unfinished), 1)
	assert_true(bool(j.c3["kingdom|beasts"]), "5 of 10 is in the band")
	assert_eq(float(j.pairs["kingdom|candlewake"].share), 0.3, "the Crown's share of the Crown-Candlewake pair")
	assert_false(bool(j.c3["kingdom|candlewake"]), "3 of 10 is under 40%")
	assert_false(bool(j.c3_ok))
	assert_eq(float(j.wick.w5), 14.5, "W5 is the median decisive length of the Candlewake pairs only")
	assert_true(bool(j.w5_band), "the design's 10-16 band, kept for the record")
	assert_eq(float(j.w5_control), 14.0, "the Crown-Clans control's median decisive game")
	assert_true(bool(j.pairs["kingdom|candlewake"].w5_near), "14.5 is within 3 turns of the control's 14")
	assert_false(bool(j.w5_ok), "W5 as restated also needs the pair's win share inside C3, and 3 of 10 misses it")
	assert_eq(float(j.wick.w1), 2.0, "W1: the median flame a battle began at")
	assert_eq(int(j.wick.w2_games), 1, "W2: games with guttering")
	assert_eq(float(j.wick.w3), 0.1, "W3: Harvest's share of the regulars gained, in the games with a Harvest ruler")
	assert_eq(int(j.wick.w3_games), 10, "every Candlewake game here has Half-Death")


## The owner's answer on card ASC-HARVEST-1211 (2026-12-12): "Measure the target over Harvest rulers only". A game whose ruler has no
## Harvest (Mother Tallow, the Vigil) harvests nothing by rule; it is left out of W3 instead of diluting it.
func test_w3_reads_only_the_games_with_a_harvest_ruler() -> void:
	assert_true(PairMatrix.has_harvest(_game("candlewake>kingdom", 1, "kingdom", 14, [], 0, "harvest_moot"), "candlewake"),
		"the Harvest Moot's Half-Death has Harvest (its data)")
	assert_true(PairMatrix.has_harvest(_game("candlewake>kingdom", 1, "kingdom", 14, [], 0, "the_long_procession"), "candlewake"),
		"the Long Procession's Half-Death has Harvest")
	assert_false(PairMatrix.has_harvest(_game("candlewake>kingdom", 1, "kingdom", 14, [], 0, "ninth_chandlers_vigil"), "candlewake"),
		"the Vigil's Mother Tallow has none")
	assert_false(PairMatrix.has_harvest(_game("kingdom>beasts", 1, "kingdom", 14), "candlewake"), "no build recorded: no Harvest")
	var rs := []
	# Two Half-Death games, Harvest 2 of 20 regulars gained each (10%: in band); two Tallow games, the same force and no Harvest.
	for i in 2:
		rs.append(_game("candlewake>kingdom", i, "kingdom", 14, [], 0, "harvest_moot", 2))
		rs.append(_game("kingdom>candlewake", i, "kingdom", 14, [], 0, "ninth_chandlers_vigil", 0))
	var j := PairMatrix.judge(rs)
	assert_eq(int(j.wick.games), 4, "all four are Candlewake games")
	assert_eq(int(j.wick.w3_games), 2, "W3 reads the two Half-Death games")
	assert_eq(int(j.wick.w3_force), 40, "their force only")
	assert_eq(float(j.wick.w3), 0.1, "Harvest 4 of 40: the Tallow games no longer dilute it")
	assert_true(bool(j.w.W3), "10% is in the 10-20% band (pooled over every game it read 5%, a miss)")
	assert_eq(float(j.wick.w3_all), 0.05, "the reading over every game, kept for the record")
	assert_true(PairMatrix.to_markdown(j).contains("in games with a Harvest ruler (2 games"), "the report says what W3 is read over")
	# With only Tallow games there is nothing to read: W3 is not met.
	var tallow := PairMatrix.judge(rs.filter(func(r): return str(r.builds.candlewake) == "ninth_chandlers_vigil"))
	assert_eq(int(tallow.wick.w3_games), 0)
	assert_false(bool(tallow.w.W3), "no Harvest ruler, no W3 reading")


func test_p1c_judges_each_side_of_the_candlewakes_path() -> void:
	var rs := []
	for i in 10:
		var red := _game("kingdom>candlewake", i, "candlewake" if i < 5 else "kingdom", 14, [], 0, "harvest_moot", 4)
		red["fork"] = "red_wake"
		var gold := _game("beasts>candlewake", i, "candlewake" if i < 8 else "beasts", 14, [], 0, "ninth_chandlers_vigil")
		gold["fork"] = "golden_wake"
		rs.append_array([red, gold])
	rs.append(_game("kingdom>candlewake", 11, "kingdom", 14))  # saved before the fork was kept: counts for neither
	var f := PairMatrix.forks(rs)
	assert_eq(f.keys().size(), 2)
	assert_eq([f.red_wake.wins, f.red_wake.decisive, f.red_wake.ok], [5, 10, true])
	assert_eq([f.golden_wake.wins, f.golden_wake.decisive, f.golden_wake.ok], [8, 10, false], "80% is outside 40-60%")
	assert_eq(f.red_wake.w3, 0.2, "4 of the 20 regulars it gained")
	assert_eq(f.golden_wake.w3, -1.0, "Mother Tallow has no Harvest to read")
	var md := PairMatrix.to_markdown(PairMatrix.judge(rs))
	assert_true(md.contains("**P1c**") and md.contains("80%") and md.contains("band 20-30%"), md)
	assert_false(PairMatrix.to_markdown(PairMatrix.judge(rs.slice(20))).contains("P1c"), "nothing to say of older results")


func test_a_candlewake_game_logs_what_the_bands_read() -> void:
	var cell: Dictionary = PairMatrix.plan().filter(func(c): return String(c.id) == "candlewake>kingdom")[0]
	var r: Dictionary = PairMatrix.play_cell(cell, [1], 4)[0]
	assert_eq(int(r.problems), 0, "the game runs clean")
	var g: Dictionary = r.wick.get("candlewake", {})
	assert_false(g.is_empty(), "the Candlewake's Wick log is kept")
	assert_eq(int(g.start_regulars), FactionData.row("candlewake").start_army.size(), "the start army's regulars")
	for key in ["recruited", "harvested", "risen", "wake_cost", "income", "cap_armies", "cap_over", "wake_at_12"]:
		assert_true(g.has(key), "the log keeps %s" % key)
	assert_true(int(g.income) > 0, "income is counted every turn")
	assert_eq(int(g.wake_at_12), -1, "a game that never reached turn 12 has no turn-12 count")


func test_the_pairs_hold_c3_and_w5_on_the_fixed_seeds() -> void:
	if not balance_enabled():
		_notes.append("balance skipped (run with -- --balance or ASCENDANT_BALANCE=1: %d games)" % (SEEDS.size() * PairMatrix.plan().size()))
		return
	var rs := []
	for cell in PairMatrix.plan():
		rs.append_array(PairMatrix.play_cell(cell, SEEDS))
	var j := PairMatrix.judge(rs)
	_notes.append(PairMatrix.to_markdown(j, "%d-%d" % [SEEDS.front(), SEEDS.back()]))
	assert_eq(int(j.problems), 0, "every game runs clean")
	for key in j.c3:
		assert_true(bool(j.c3[key]), "C3: %s's first faction wins %d%% of %d decisive games (band 40-60%%)" % [key,
			roundi(float(j.pairs[key].share) * 100.0), int(j.pairs[key].decisive)])
	assert_true(bool(j.w5_ok), "W5 (restated 2026-12-10): each Candlewake pair's median within %d turns of the Crown-Clans control's %s, inside C3: %s" % [
		int(PairMatrix.W5_WITHIN), str(j.get("w5_control", "?")), str(j.pairs.keys().map(func(k): return "%s %s" % [k, str(j.pairs[k].median)]))])
