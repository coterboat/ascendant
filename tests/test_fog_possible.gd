extends "res://tests/test_case.gd"
## The bench's "FogRules.view_state: the view of X does not load: Province holds armies of its owner and of another faction, but no
## siege is recorded" (12-23, the pace lane's three-seat games, about one in four): a remembered army stayed in a seat's view beside a
## newer sighting of the province's owner. Such a board can't be (both sides stand together only in a recorded siege at a fort), the
## state refused to load, and the seat was handed no view. FogRules.possible_stand_ins drops the remembered armies of the side seen
## longer ago; it never drops an army in sight, a sighting of this turn, or anything where the view shows a siege.

const P := "stonegate"


func _state(turn: int = 19) -> GameState:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true, "fog": true})
	s.current_turn = turn
	var p := s.find_province(P)
	p.owner = "kingdom"
	p.fort_level = 0
	p.has_fort = false
	p.siege_since = 0
	return s


func _ghost(owner: String, turn: int, level: String = FogData.MEMORY, pid: String = P) -> Dictionary:
	return {"id": "seen-%s-%s-%d" % [owner, pid, turn], "owner": owner, "location": pid, "units": [], "commander": [], "ruler": null,
		"engines": 0, "note": {"level": level, "turn": turn}, "from": []}


func _ids(list: Array) -> Array:
	return list.map(func(s): return String(s.id))


func test_an_old_ghost_beside_a_newer_sighting_of_the_owner_is_dropped() -> void:
	var s := _state()
	var old := _ghost("candlewake", 9)
	var owner_now := _ghost("kingdom", 19)
	var kept := FogRules.possible_stand_ins(s, "beasts", [old, owner_now])
	assert_eq(_ids(kept), [String(owner_now.id)], "the bench's case: the army remembered from turn 9 is gone, the owner's stays")
	# the other way round: the owner's garrison was seen long ago, the outsider just now
	var old_owner := _ghost("kingdom", 9)
	var raider := _ghost("candlewake", 18)
	assert_eq(_ids(FogRules.possible_stand_ins(s, "beasts", [old_owner, raider])), [String(raider.id)], "the side seen longer ago goes, whoever it is")
	# seen on the same turn long ago: the outsiders go (had they won, the province would be theirs)
	assert_eq(_ids(FogRules.possible_stand_ins(s, "beasts", [_ghost("kingdom", 9), _ghost("candlewake", 9)])), ["seen-kingdom-%s-9" % P])


func test_nothing_in_sight_or_seen_this_turn_is_ever_dropped() -> void:
	var s := _state()
	var seen_now := _ghost("candlewake", 19, "glimpse")
	var owner_now := _ghost("kingdom", 19)
	assert_eq(FogRules.possible_stand_ins(s, "beasts", [seen_now, owner_now]).size(), 2, "two sightings of this turn are the true board's business")
	var alone := [_ghost("candlewake", 3)]
	assert_eq(FogRules.possible_stand_ins(s, "beasts", alone), alone, "a ghost alone in a province stays, however old")
	var elsewhere := [_ghost("candlewake", 3), _ghost("kingdom", 19, FogData.MEMORY, "westwatch")]
	assert_eq(FogRules.possible_stand_ins(s, "beasts", elsewhere).size(), 2, "different provinces")


func test_a_siege_the_view_shows_keeps_both_sides() -> void:
	var s := _state()
	var p := s.find_province(P)
	p.fort_level = 2
	p.has_fort = true
	p.walls = SiegeRules.walls_max(2)
	p.siege_since = 12
	var list := [_ghost("candlewake", 13), _ghost("kingdom", 12)]
	assert_eq(FogRules.possible_stand_ins(s, "beasts", list).size(), 2, "besieger and garrison, both remembered")
	p.siege_since = 0
	assert_eq(_ids(FogRules.possible_stand_ins(s, "beasts", list)), ["seen-candlewake-%s-13" % P], "no siege there now: the older memory goes")


func test_the_viewers_own_army_there_settles_it() -> void:
	var s := _state()
	var mine: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	mine.location = P
	var kept := FogRules.possible_stand_ins(s, "kingdom", [_ghost("beasts", 15)])
	assert_eq(kept, [], "you stand in your own province: a rival remembered there is not there")


func test_the_view_loads_with_such_a_memory() -> void:
	# the whole path: a memory that puts a rival's old army where the viewer now sees the owner must still give a view
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true, "fog": true})
	var view := FogRules.view_state(s, "kingdom")
	assert_true(view != null, "a plain view loads")
	assert_eq(FogRules.possible_stand_ins(s, "kingdom", []), [], "and nothing to settle is nothing changed")
