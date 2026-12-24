extends "res://tests/test_case.gd"
## One host from turn 15 in games of three (AIWick.host_from, docs/cloud-run-1223-ai.md): off as the game ships; on, a people that keeps a
## flame gathers its bands and its host marches at a rival province it can take.

const F := preload("res://tests/siege_fixtures.gd")
const WAKE := "candlewake"
const CROWN := "kingdom"

static var _shipped := AIWick.host_from


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		AIWick.host_from = _shipped


func _state(turn: int) -> GameState:
	var errors := []
	var s := GameState.create(5, [CROWN, "beasts", WAKE], {"land_win": true}, {}, errors, "noonfork")
	assert_eq(errors, [])
	s.armies.clear()
	for p in s.provinces:
		if not p.is_capital:
			p.owner = ""
	for f in s.factions:
		f.gold = 0
	s.current_turn = turn - 1
	return s


func _army(s: GameState, id: String, fid: String, at: String, n: int) -> void:
	var units := []
	units.resize(n)
	units.fill(String(s.find_faction(fid).unit_types[0].id))
	s.armies.append(F.army(s, [id, fid, at, units]))


func _brain(s: GameState, fid: String, level: String = "normal") -> AIPlayer:
	var ai := AIPlayer.new()
	ai._begin(s, fid, SeededRNG.new(1), level)
	return ai


func test_when_it_gathers() -> void:
	assert_eq(_shipped, 0, "off as the game ships")
	AIWick.host_from = 15
	assert_true(_brain(_state(15), WAKE)._wick.hosting())
	assert_false(_brain(_state(14), WAKE)._wick.hosting(), "not before the turn")
	assert_false(_brain(_state(15), CROWN)._wick.hosting(), "only a people with a flame")
	assert_false(_brain(_state(15), WAKE, "easy")._wick.hosting())
	AIWick.host_from = 0
	assert_false(_brain(_state(15), WAKE)._wick.hosting())


func test_the_host_picks_a_rival_it_beats() -> void:
	AIWick.host_from = 15
	var s := _state(15)
	var home: String = s.find_faction(WAKE).capital
	var next: String = s.find_province(home).neighbors[0]
	s.find_province(next).owner = CROWN
	_army(s, "candlewake-1", WAKE, home, 12)
	var ai := _brain(s, WAKE)
	assert_eq(ai._wick.host_target(home, ai._mine), next, "a rival's open land next door")
	_army(s, "kingdom-1", CROWN, next, 60)
	ai = _brain(s, WAKE)
	assert_ne(ai._wick.host_target(home, ai._mine), next, "not where a much bigger army stands")
