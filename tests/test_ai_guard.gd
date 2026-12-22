extends "res://tests/test_case.gd"
## Tickets 13, 14 and 18: the capital guard and its switch (AIPlayer.guard; on in games of three as the game ships,
## docs/cloud-run-1222-landwin.md). With it on, an enemy army three moves from the capital calls a host three moves out back to two,
## where the near ring (two moves) can still bring it home in time; with it off the host goes about its business.

const F := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"
const CLANS := "beasts"


func _d(s: GameState, a: String, b: String) -> int:
	return int(FogRules.distances(s, a, 99).get(b, 99))


## Two provinces three moves from Crownkeep and at least two moves from each other (by id), or [].
func _far_pair(s: GameState) -> Array:
	var ids: Array = s.provinces.filter(func(p): return not p.is_capital and _d(s, p.id, "crownkeep") == 3).map(func(p): return p.id)
	ids.sort()
	for a in ids:
		for b in ids:
			if a != b and _d(s, a, b) >= 2:
				return [a, b]
	return []


## The Crown's host of 12 three moves from an empty Crownkeep, the Clans' 12 three moves from it on another side, no gold to
## recruit with. {"state", "host_at"}.
func _staged() -> Dictionary:
	var s := F.state([])
	var pair := _far_pair(s)
	assert_eq(pair.size(), 2, "the Twin Isle has two such provinces")
	s.armies.append(F.army(s, ["kingdom-1", CROWN, pair[0], F.units("knights", 6) + F.units("spearmen", 6)]))
	s.armies.append(F.army(s, ["beasts-1", CLANS, pair[1], F.units("war_bear", 6) + F.units("tuskers", 6)]))
	s.find_province(pair[0]).owner = CROWN
	s.find_province(pair[1]).owner = CLANS
	s.find_faction(CROWN).gold = 0
	s.current_turn = 9
	return {"state": s, "host_at": pair[0]}


func _host_ends(st: Dictionary, switch: String) -> Dictionary:
	var shipped := [AIPlayer.guard, AIPlayer.guard_seats]
	AIPlayer.guard = switch
	AIPlayer.guard_seats = 2
	var ai := AIPlayer.new()
	var orders := ai.plan_orders(st.state, CROWN, SeededRNG.new(7), "normal")
	AIPlayer.guard = shipped[0]
	AIPlayer.guard_seats = shipped[1]
	var to := String(st.host_at)
	for o in orders:
		if o is MoveOrder and o.army_id == "kingdom-1":
			to = o.to
	return {"d": _d(st.state, to, "crownkeep"), "notes": ai.last_plan_notes()}


func test_the_guard_ships_on_for_games_of_three_only() -> void:
	assert_eq([AIPlayer.guard, AIPlayer.guard_seats], ["guard", 3], "nothing sets them but the bench")
	var ai := AIPlayer.new()
	ai._begin(F.state([]), CROWN, SeededRNG.new(1), "normal")
	assert_eq(int(ai._guard_now().reach), 2, "a game of two plays as it did")
	ai._begin(GameState.create(5, [CROWN, CLANS, "candlewake"], {}, {}, [], "noonfork"), CROWN, SeededRNG.new(1), "normal")
	assert_eq(int(ai._guard_now().reach), 3, "a game of three has it")
	assert_eq(int(AIPlayer.GUARDS[""].reach), 2)


func test_with_the_guard_on_a_host_three_moves_out_comes_back_to_two() -> void:
	var st := _staged()
	var on := _host_ends(st, "guard")
	assert_true(int(on.d) <= 2, "the host ends the turn two moves from Crownkeep or nearer (%d): %s" % [on.d, on.notes])
	var said: Array = on.notes.filter(func(n): return String(n).begins_with("Covering Crownkeep") or String(n).begins_with("Guarding Crownkeep"))
	assert_eq(said.size(), 1, "one note says why: %s" % [on.notes])
	if said.size() == 1:
		assert_true(String(said[0]).contains("in two turns"), String(said[0]))


func test_with_the_guard_off_the_same_host_is_not_called_back() -> void:
	var st := _staged()
	var off := _host_ends(st, "")
	assert_false(off.notes.any(func(n): return String(n).begins_with("Covering Crownkeep") or String(n).begins_with("Guarding Crownkeep")),
		"no far ring: %s" % [off.notes])


func test_the_weaker_guard_asks_only_for_an_even_chance() -> void:
	assert_true(float(AIPlayer.GUARDS["guard_even"].need) < float(AIPlayer.HOLD_TARGET["normal"]))
	assert_eq(int(AIPlayer.GUARDS["guard_even"].reach), 3)
