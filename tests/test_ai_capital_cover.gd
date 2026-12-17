extends "res://tests/test_case.gd"
## 12-10, the capital cover over the siege pull (both newcomers of rounds 6 and 7 took a computer's capital while its host was
## away besieging): in a game of three, where a fallen capital puts the seat out, an army of ours besieging an enemy fort two
## moves from home comes back to cover the capital when a rival army two moves away could stand next to it after this turn and
## the capital would not hold (AIPlayer._cover_capital). In a two-seat game the siege keeps its old rule (the byte gate), so the
## same position there leaves the siege as it was. Positions are found from the map.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const SEED := 23


func _army(s: GameState, owner: String, at: String, type_id: String, n: int) -> Army:
	var f := s.find_faction(owner)
	var a := Army.new()
	a.id = s.new_army_id(owner)
	a.owner = owner
	a.location = at
	var ut := TurnResolver.recruitable_type(f, type_id)
	for i in n:
		a.units.append(Unit.new(ut, owner))
	WickRules.light(s, a)
	s.armies.append(a)
	return a


func _d(s: GameState, a: String, b: String) -> int:
	return int(FogRules.distances(s, a, 99).get(b, 99))


## A Crown siege at a Clans fort two moves from the Crown capital, and a Candlewake army two moves from the capital on another
## side, the capital empty. {"state", "siege", "fort"} or {} when the map has no such places.
func _staged(seats: Array, map_id: String) -> Dictionary:
	var errors := []
	var s := GameState.create(SEED, seats, {"sieges": true}, {}, errors, map_id)
	assert_eq(errors, [], "the game builds")
	for a in s.armies.duplicate():
		if a.ruler == null:
			s.armies.erase(a)
	var cap := s.find_faction(CROWN).capital
	var ids: Array = s.provinces.map(func(p): return p.id)
	ids.sort()
	var fort := ""
	var foe_at := ""
	for pid in ids:
		var p := s.find_province(String(pid))
		if p.is_capital or _d(s, String(pid), cap) != 2:
			continue
		if fort.is_empty():
			fort = String(pid)
		elif foe_at.is_empty() and _d(s, String(pid), fort) >= 2:
			foe_at = String(pid)
	if fort.is_empty() or foe_at.is_empty():
		return {}
	var f := s.find_province(fort)
	f.owner = CLANS
	f.has_fort = true
	f.fort_level = maxi(1, f.fort_level)
	f.walls = maxi(4, f.walls)
	_army(s, CLANS, fort, "tuskers", 2)
	var siege := _army(s, CROWN, fort, "spearmen", 6)
	s.find_province(foe_at).owner = WAKE if seats.has(WAKE) else CLANS
	_army(s, WAKE if seats.has(WAKE) else CLANS, foe_at, "wickwardens" if seats.has(WAKE) else "tuskers", 10)
	s.find_faction(CROWN).gold = 0  # no recruits to hold the capital: only the siege can
	return {"state": s, "siege": siege, "fort": fort}


func _plan(s: GameState) -> Dictionary:
	var ai := AIPlayer.new()
	ai.configure(SEED, 0)
	var orders := ai.plan_orders(s, CROWN, SeededRNG.new(SEED), "normal")
	var moves := {}
	for o in orders:
		if o is MoveOrder:
			moves[o.army_id] = o.to
	return {"orders": orders, "moves": moves, "notes": ai.last_plan_notes()}


func test_in_a_game_of_three_the_siege_comes_home_to_cover_the_capital() -> void:
	var st := _staged([CROWN, CLANS, WAKE], "noonfork")
	assert_true(not st.is_empty(), "Noonfork has a fort and a rival two moves from the Crown capital")
	var s: GameState = st.state
	var plan := _plan(s)
	var to := String(plan.moves.get(st.siege.id, st.fort))
	var cap := s.find_faction(CROWN).capital
	assert_true(_d(s, to, cap) <= 1, "the siege leaves %s for the capital's cover (went to %s): %s" % [st.fort, to, plan.notes])
	assert_true(plan.notes.any(func(n): return String(n).begins_with("Covering") or String(n).begins_with("Guarding")),
		"a note says why: %s" % [plan.notes])
	assert_false(plan.orders.any(func(o): return o is SiegeOrder and o.action == SiegeOrder.STORM and o.province == st.fort),
		"and no storm is ordered there")


# --- ticket 04: the cover runs without forts and sieges too -----------------------------------------

const F := preload("res://tests/siege_fixtures.gd")


## Newcomer round 3's turn 15 (tests/test_ai_sieges.gd's _turn_15) in a game without forts and sieges: the Clans' main army at
## Blackwood, two moves from Fangridge, a small garrison at home, and the Crown's army at Wildmoor, two moves from Fangridge too.
func _turn_15_without_sieges() -> GameState:
	var s := GameState.create(99, [CROWN, CLANS], {})
	assert_false(s.sieges, "a game without sieges")
	s.armies.clear()
	for spec in [["beasts-1", CLANS, "blackwood", F.units("war_bear", 8) + F.units("tuskers", 8) + ["warchief"]],
			["beasts-2", CLANS, "fangridge", F.units("fangthrowers", 2)],
			["kingdom-1", CROWN, "wildmoor", F.units("knights", 6) + F.units("spearmen", 6) + ["knight_captain"]],
			["kingdom-2", CROWN, "crownkeep", F.units("spearmen", 3)]]:
		s.armies.append(F.army(s, spec))
	for pid in ["blackwood", "ebonpeak", "ironspike", "bloodfen"]:
		s.find_province(pid).owner = CLANS
	s.find_province("wildmoor").owner = CROWN
	s.current_turn = 14
	return s


func test_without_sieges_the_main_army_still_comes_back_within_reach_of_an_open_capital() -> void:
	var s := _turn_15_without_sieges()
	assert_eq(_d(s, "wildmoor", "fangridge"), 2, "the Crown is two moves from Fangridge")
	assert_eq(_d(s, "blackwood", "fangridge"), 2, "and so is the main army")
	var ai := AIPlayer.new()
	var orders := ai.plan_orders(s, CLANS, SeededRNG.new(7), "normal")
	var main := orders.filter(func(o): return o is MoveOrder and o.army_id == "beasts-1")
	assert_eq(main.size(), 1, "the main army moves: %s" % [orders.map(func(o): return o.describe())])
	if main.size() == 1:
		assert_eq(_d(s, String(main[0].to), "fangridge"), 1, "it ends the turn next to Fangridge: %s" % main[0].describe())
	assert_true(ai.last_plan_notes().any(func(n): return String(n).begins_with("Covering Fangridge:")), "the note says why: %s" % [ai.last_plan_notes()])
	for o in orders:
		assert_eq(TurnResolver.check_move(s, CLANS, o).size() if o is MoveOrder else 0, 0, "a legal order: %s" % o.describe())
