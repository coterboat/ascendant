extends "res://tests/test_case.gd"
## The computer and the land win (AILand, LandWin; docs/cloud-run-1222-landwin.md): it breaks a rival's hold on the last turn, with
## the capital's garrison only when nothing else will do and with nothing calling the march off; it marches on a rival that is
## close; near the share itself it goes for land, finishes the win when it is within reach, and holding it, it stands on what it needs. In a game without the rule nothing
## of it runs.

const F := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"


static var _shipped := AIPlayer.land_play  # what the game ships with, read once; _state() turns this play on for the test
static var _closes := AIPlayer.closes_land


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		AIPlayer.land_play = _shipped
		AIPlayer.closes_land = _closes


## A bare board of three on Noonfork: no armies, each faction on its capital only, no gold.
func _state(land_win: bool = true) -> GameState:
	AIPlayer.land_play = "hold"
	var errors := []
	var s := GameState.create(5, [CROWN, CLANS, WAKE], {"land_win": land_win}, {}, errors, NOON)
	assert_eq(errors, [])
	s.armies.clear()
	for p in s.provinces:
		if not p.is_capital:
			p.owner = ""
	for f in s.factions:
		f.gold = 0
	s.current_turn = 9
	return s


func _own(s: GameState, fid: String, pids: Array) -> void:
	for pid in pids:
		s.find_province(pid).owner = fid


## The Clans hold 12 (13 with `extra`): all but the Crown's and the Candlewake's own corners.
func _clans_hold(s: GameState, extra: bool = false) -> void:
	_own(s, CLANS, ["grimtor", "redfallow", "ravenhold", "bramblewood", "threeways", "midfold", "ashgate", "hollowcross", "oakenshaw", "goldmead", "gloamwood"])
	if extra:
		_own(s, CLANS, ["highgate"])
	s.land_held = {CLANS: 1}


func _army(s: GameState, id: String, fid: String, at: String, unit: String, n: int) -> void:
	s.armies.append(F.army(s, [id, fid, at, F.units(unit, n)]))


func _plan(s: GameState, fid: String, level: String = "normal") -> Dictionary:
	var ai := AIPlayer.new()
	var to := {}
	for o in ai.plan_orders(s, fid, SeededRNG.new(7), level):
		if o is MoveOrder:
			to[o.army_id] = o.to
	return {"to": to, "notes": ai.last_plan_notes()}


func test_it_breaks_a_hold_that_wins_this_turn() -> void:
	var s := _state()
	_clans_hold(s)
	_own(s, CROWN, ["highgate"])
	_army(s, "kingdom-1", CROWN, "highgate", "spearmen", 6)
	var p := _plan(s, CROWN)
	assert_true(["hollowcross", "gloamwood"].has(p.to.get("kingdom-1", "")), "it marches on Clans land: %s" % [p])
	assert_true(String(p.notes[0]).begins_with("Stopping the Thornmane Clans, who win by land when this turn ends"), str(p.notes))


func test_the_garrison_goes_last_and_only_when_it_must() -> void:
	var s := _state()
	_clans_hold(s)
	_own(s, CROWN, ["highgate"])
	_army(s, "kingdom-1", CROWN, "highgate", "spearmen", 6)
	_army(s, "kingdom-2", CROWN, "highgate", "spearmen", 6)
	_army(s, "kingdom-3", CROWN, "crownkeep", "spearmen", 6)
	var p := _plan(s, CROWN)
	var broke: Array = p.to.values().filter(func(pid): return s.find_province(pid).owner == CLANS)
	assert_true(broke.size() >= 2, "one more than it needs, against what they take this turn: %s" % [p])
	assert_false(String(p.notes[0]).contains("Goldmead"), "the field armies are enough: %s" % [p.notes])
	# only the garrison is left to do it, with a Clans host two moves from the capital: it goes, and the capital's cover leaves it be
	s = _state()
	_clans_hold(s)
	_army(s, "kingdom-3", CROWN, "crownkeep", "spearmen", 6)
	_army(s, "beasts-1", CLANS, "oakenshaw", "tuskers", 5)
	p = _plan(s, CROWN)
	assert_eq(p.to.get("kingdom-3", ""), "goldmead", str(p))
	assert_true(_plan(s, CROWN, "easy").notes[0].contains("no army of ours can reach"), "the easy computer keeps its garrison home")


func test_it_takes_as_many_as_must_fall() -> void:
	var s := _state()
	_clans_hold(s, true)
	assert_eq(LandWin.land(s, CLANS) - LandWin.need(s) + 1, 2)
	_own(s, CROWN, ["larkhill"])
	for i in 3:
		_army(s, "kingdom-%d" % (i + 1), CROWN, ["larkhill", "crownkeep", "crownkeep"][i], "spearmen", 5)
	var p := _plan(s, CROWN)
	var broke := {}
	for pid in p.to.values():
		if s.find_province(pid).owner == CLANS:
			broke[pid] = true
	assert_eq(broke.size(), 2, "Highgate and Goldmead both: %s" % [p])


func test_a_close_rival_is_the_one_to_march_on() -> void:
	# The Candlewake's capital is one move nearer; the Clans are close to winning by land.
	var s := _state()
	_own(s, CLANS, ["grimtor", "redfallow", "ravenhold", "bramblewood", "threeways", "midfold", "ashgate", "hollowcross", "oakenshaw"])
	assert_eq(LandWin.land(s, CLANS), LandWin.need(s) - LandWin.NEAR)
	_army(s, "kingdom-1", CROWN, "highgate", "spearmen", 6)
	var ai := AIPlayer.new()
	ai._begin(s, CROWN, SeededRNG.new(1), "normal")
	assert_eq(ai._objective_for("highgate"), "fangridge", "the Clans' capital, though Vigilmere is nearer")
	assert_true(ai._race.capture_bonus(s.find_province("hollowcross")) > ai._race.capture_bonus(s.find_province("larkhill")), "and their land is worth more")
	s.land_win = false
	ai._begin(s, CROWN, SeededRNG.new(1), "normal")
	assert_eq(ai._objective_for("highgate"), "vigilmere", "without the rule, the nearer one")
	assert_eq(ai._race.capture_bonus(s.find_province("hollowcross")), 0.0)


func test_near_the_share_it_walks_to_land_instead_of_massing() -> void:
	var s := _state()
	_own(s, CROWN, ["larkhill", "goldmead", "highgate", "oakenshaw", "hollowcross", "gloamwood", "midfold"])
	_army(s, "kingdom-1", CROWN, "larkhill", "spearmen", 6)
	var ai := AIPlayer.new()
	ai._begin(s, CROWN, SeededRNG.new(1), "normal")
	assert_true(ai._race.racing, "8 of 12")
	var claimed := {}
	var step := ai._race.land_step("highgate", ai._mine, claimed)
	assert_true(["hollowcross", "gloamwood"].has(step), "toward the nearest free land: %s" % step)
	assert_eq(claimed.size(), 1, "and no other army goes for the same one")
	s.find_province("midfold").owner = ""
	ai._begin(s, CROWN, SeededRNG.new(1), "normal")
	assert_false(ai._race.racing, "7: not yet")
	assert_eq(ai._race.land_step("highgate", ai._mine, {}), "")


## 12-30: the Crown one short of 12, with a small army on Midfold and an open province next door to it. The test puts the Clans host
## it cannot stand up to beside it.
func _one_short() -> GameState:
	var s := _state()
	_own(s, CROWN, ["larkhill", "goldmead", "highgate", "oakenshaw", "hollowcross", "gloamwood", "midfold", "ashgate", "paleford", "ravenhold"])
	assert_eq(LandWin.need(s) - LandWin.land(s, CROWN), 1)
	_army(s, "kingdom-1", CROWN, "midfold", "spearmen", 2)
	_army(s, "beasts-1", CLANS, "grimtor", "tuskers", 1)
	return s


func test_the_share_within_reach_is_taken_before_pulling_back() -> void:
	var s := _one_short()
	var open: Array = s.find_province("midfold").neighbors.filter(func(n): return s.find_province(n).owner != CROWN)
	assert_false(open.is_empty(), "an open province next door")
	for n in s.find_province("midfold").neighbors:
		if s.find_province(n).owner == CROWN:
			_army(s, "beasts-2", CLANS, n, "tuskers", 8)  # a host next door it can't stand up to
			break
	AIPlayer.closes_land = true
	var p := _plan(s, CROWN)
	assert_true(open.has(p.to.get("kingdom-1", "")), "it takes the last one: %s" % [p])
	assert_true(String(p.notes[0]).begins_with("Finishing the win by land"), str(p.notes))


func test_it_finishes_only_what_it_can_finish() -> void:
	AIPlayer.closes_land = true
	var s := _one_short()
	s.find_province("larkhill").owner = ""
	s.find_province("goldmead").owner = ""
	assert_eq(LandWin.need(s) - LandWin.land(s, CROWN), 3)
	var p := _plan(s, CROWN)
	assert_false(p.notes.any(func(n): return String(n).begins_with("Finishing the win")), "one army, three short: %s" % [p.notes])
	s = _one_short()
	s.land_held = {CROWN: 1}
	_own(s, CROWN, ["threeways"])
	p = _plan(s, CROWN)
	assert_false(p.notes.any(func(n): return String(n).begins_with("Finishing the win")), "counting already: hold_claim's business: %s" % [p.notes])
	AIPlayer.closes_land = false
	p = _plan(_one_short(), CROWN)
	assert_false(p.notes.any(func(n): return String(n).begins_with("Finishing the win")), "the switch: %s" % [p.notes])


## Two armies and two open provinces, one of which only the first army reaches: each army gets its own.
func test_each_army_takes_a_province_of_its_own() -> void:
	var s := _state()
	var ai := AIPlayer.new()
	_own(s, CROWN, ["highgate"])
	_army(s, "kingdom-1", CROWN, "highgate", "spearmen", 4)
	_army(s, "kingdom-2", CROWN, "highgate", "spearmen", 4)
	ai._begin(s, CROWN, SeededRNG.new(1), "normal")
	var pairs := ai._race._pair_off(ai._mine, {}, {})
	assert_eq(pairs.size(), 2, str(pairs.keys()))
	assert_true(pairs.values()[0].army != pairs.values()[1].army)
	assert_true(ai._race._pair_off(ai._mine, {"kingdom-1": "crownkeep", "kingdom-2": "crownkeep"}, pairs).keys().all(func(pid): return s.find_province("crownkeep").neighbors.has(pid)), "next turn's are next to where they will stand")


## The capital comes first: a garrison under threat is not sent off to finish the count.
func test_a_threatened_capital_keeps_its_garrison() -> void:
	AIPlayer.closes_land = true
	var s := _one_short()
	s.armies.clear()
	var home := s.find_province("crownkeep")
	for n in home.neighbors:
		s.find_province(n).owner = CROWN
	var near: String = home.neighbors[0]
	s.find_province(near).owner = ""
	_army(s, "kingdom-1", CROWN, "crownkeep", "spearmen", 6)
	_army(s, "beasts-1", CLANS, home.neighbors[1], "tuskers", 5)
	var p := _plan(s, CROWN)
	assert_false(p.to.has("kingdom-1") and p.to["kingdom-1"] == near, "it stays: %s" % [p])


func test_holding_the_share_it_stands_on_what_it_needs() -> void:
	var s := _state()
	_own(s, CROWN, ["larkhill", "goldmead", "highgate", "oakenshaw", "hollowcross", "gloamwood", "midfold", "threeways", "ravenhold", "ashgate", "paleford"])
	s.land_held = {CROWN: 1}
	_army(s, "kingdom-1", CROWN, "gloamwood", "knights", 6)
	_army(s, "candlewake-1", WAKE, "vigilmere", "wickwardens", 2)
	var p := _plan(s, CROWN)
	assert_eq(p.to.get("kingdom-1", ""), "paleford", "the one province the Candlewake can reach: %s" % [p])
	assert_true(p.notes.any(func(n): return String(n).begins_with("Holding on for the win by land: standing at Paleford")), str(p.notes))


func test_without_the_rule_nothing_runs() -> void:
	var s := _state(false)
	_own(s, CLANS, ["grimtor", "redfallow", "ravenhold", "bramblewood", "threeways", "midfold", "ashgate", "hollowcross", "oakenshaw", "goldmead", "gloamwood"])
	_army(s, "kingdom-1", CROWN, "crownkeep", "spearmen", 6)
	var p := _plan(s, CROWN)
	assert_false(p.notes.any(func(n): return String(n).contains("win by land") or String(n).contains("for the win")), str(p.notes))


func test_the_clans_build_proposal_is_off_and_touches_only_games_of_three() -> void:
	assert_eq(AIPlayer.three_seat_builds, {}, "a proposal: nothing in the game sets it")
	var sd := 1
	while String(BuildScreen.computer_build(CLANS, sd, 1).preset) != "blood_of_the_fang":
		sd += 1
	assert_eq(String(BuildScreen.computer_build(CLANS, sd, 1, 3).preset), "blood_of_the_fang", "off: the roll")
	AIPlayer.three_seat_builds = AIPlayer.CLANS_PLAY_MOOT
	assert_eq(String(BuildScreen.computer_build(CLANS, sd, 1, 3).preset), "clan_moot", "on, three seats: Clan Moot instead")
	assert_eq(String(BuildScreen.computer_build(CLANS, sd, 1).preset), "blood_of_the_fang", "two seats: the roll")
	AIPlayer.three_seat_builds = {}
	var a := SeededRNG.new(9)
	var b := SeededRNG.new(9)
	AIPlayer.choose_build(null, CLANS, a, 3)
	AIPlayer.choose_build(null, CLANS, b)
	assert_eq(a.randi_range(0, 1 << 20), b.randi_range(0, 1 << 20), "the same dice after it either way")
