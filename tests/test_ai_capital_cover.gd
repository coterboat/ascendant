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
