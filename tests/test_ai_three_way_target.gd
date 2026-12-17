extends "res://tests/test_case.gd"
## Newcomer round 6 (a game of three on Noonfork): both computers marched on the rival they saw fewer fighters of, so both piled onto the
## weakest, usually the person ("it felt like 2 against 1"), while the leader grew. With two rival capitals as near, the computer now
## marches on the one whose faction holds more land (public knowledge), and a rival that pulls ahead by AIPlayer.LEAD_MARGIN provinces
## counts as a step nearer, so it is never ignored (AIPlayer._objective_for). Fewer fighters seen is only the next tie-break; with one
## rival nothing changes (the two-seat byte gate).

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"


func _state() -> GameState:
	var errors := []
	var s := GameState.create(4242, [CROWN, CLANS, WAKE], {}, {}, errors, NOON)
	assert_eq(errors, [], "the game is created")
	return s


func _ai_for(s: GameState, fid: String) -> AIPlayer:
	var ai := AIPlayer.new()
	ai._begin(s, fid, SeededRNG.new(5), "normal")
	return ai


## `n` more units of its first type in `fid`'s first army, so we see more of it.
func _grow(s: GameState, fid: String, n: int) -> void:
	var a: Army = s.armies.filter(func(x): return x.owner == fid)[0]
	for i in n:
		a.units.append(Unit.new(s.find_faction(fid).unit_types[0], fid))


func test_two_capitals_as_near_and_as_much_land_the_fewer_fighters_as_before() -> void:
	var s := _state()
	_grow(s, CLANS, 20)
	var ai := _ai_for(s, CROWN)
	assert_eq(ai._d("crownkeep", "fangridge"), ai._d("crownkeep", "vigilmere"), "fixture: both rival capitals as near")
	assert_eq(ai._objective_for("crownkeep"), "vigilmere", "the same land: the one we see fewer fighters of")


func test_the_rival_with_more_land_is_the_objective_whatever_its_fighters() -> void:
	var s := _state()
	_grow(s, CLANS, 20)  # the Clans look stronger...
	s.find_province("midfold").owner = CLANS  # ...and hold one province more
	var ai := _ai_for(s, CROWN)
	assert_eq(ai._land_of(CLANS), ai._land_of(WAKE) + 1)
	assert_eq(ai._objective_for("crownkeep"), "fangridge", "the leader in land, not the one that looks weakest")


func test_a_rival_pulling_ahead_counts_as_a_step_nearer() -> void:
	var s := _state()
	var ai := _ai_for(s, CROWN)
	# From Midfold (the Candlewake's middle province) their capital is a step nearer than the Clans'.
	assert_eq(ai._d("midfold", "vigilmere") + 1, ai._d("midfold", "fangridge"), "fixture: Vigilmere is a step nearer")
	assert_eq(ai._objective_for("midfold"), "vigilmere", "level land: the nearer")
	s.find_province("hollowcross").owner = CLANS
	ai = _ai_for(s, CROWN)
	assert_eq(ai._objective_for("midfold"), "vigilmere", "one province ahead is not pulling ahead")
	s.find_province("gloamwood").owner = CLANS
	ai = _ai_for(s, CROWN)
	assert_true(ai._land_of(CLANS) >= ai._land_of(WAKE) + AIPlayer.LEAD_MARGIN, "fixture: the Clans pull ahead")
	assert_eq(ai._objective_for("midfold"), "fangridge", "a rival pulling ahead is not ignored for one step")


func test_one_rival_is_just_the_nearest() -> void:
	var errors := []
	var s := GameState.create(4242, [CROWN, CLANS], {}, {}, errors, NOON)
	assert_eq(errors, [])
	var ai := _ai_for(s, CROWN)
	assert_eq(ai._objective_for("crownkeep"), "fangridge")


## 12-17 (the story review's finding 3): judging a siege of a rival's fort in the open, only that rival's armies come to its help; a
## third faction's host next to the fort is no ally of the garrison (it counted as one, and whole hosts sat off a weak rival's fort).
func _siege_view(with_wake: bool) -> GameState:
	var errors := []
	var s := GameState.create(4242, [CROWN, CLANS, WAKE], {"sieges": true}, {}, errors, NOON)
	assert_eq(errors, [], "the game is created")
	assert_true(s.sieges, "fixture: a game with sieges")
	var keep := s.armies.filter(func(a): return a.owner == CROWN and a.ruler == null).slice(0, 1) \
		+ s.armies.filter(func(a): return a.owner == CLANS and a.ruler == null).slice(0, 1) \
		+ (s.armies.filter(func(a): return a.owner == WAKE and a.ruler == null).slice(0, 1) if with_wake else [])
	s.armies.clear()
	for a in keep:
		s.armies.append(a)
	var crown: Army = keep[0]
	crown.location = "grimtor"
	s.find_province("grimtor").owner = CROWN
	for i in 25:
		crown.units.append(Unit.new(s.find_faction(CROWN).unit_types[2], CROWN))
	keep[1].location = "fangridge"
	if with_wake:
		var wake: Army = keep[2]
		wake.location = "redfallow"
		s.find_province("redfallow").owner = WAKE
		for i in 60:
			wake.units.append(Unit.new(s.find_faction(WAKE).unit_types[0], WAKE))
	s.current_turn = 12
	return s


func test_a_third_faction_s_host_is_no_ally_of_the_garrison_in_the_open() -> void:
	var rates := []
	for with_wake in [false, true]:
		var s := _siege_view(with_wake)
		var ai := _ai_for(s, CROWN)
		var crown := s.armies.filter(func(a): return a.owner == CROWN)
		rates.append(float(ai._sieges._open_odds("fangridge", crown, true).rate))
	assert_true(rates[0] > 0.5, "fixture: the Crown's host beats the Clans' garrison in the open: %s" % [rates])
	assert_eq(rates[1], rates[0], "the Candlewake's host at Redfallow doesn't fight for the Clans: %s" % [rates])
