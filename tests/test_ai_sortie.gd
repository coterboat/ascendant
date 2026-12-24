extends "res://tests/test_case.gd"
## The garrison that steps out of its capital (AIPlayer._sortie, docs/cloud-run-1223-ai.md). Twin Isle: the Crown's capital Crownkeep; a
## small Clans army at Greenglade (next to Rivermarch) and the big one at Stonegate (next to Westwatch) are both two moves away, and added
## together they are too much for this turn's recruits, which used to keep the whole garrison in.

const Policies := preload("res://tools/autoplay/policies.gd")

static var _shipped := AIPlayer.sorties


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		AIPlayer.sorties = _shipped


func _many(id: String, n: int) -> Array:
	var out := []
	out.resize(n)
	out.fill(id)
	return out


func _state(specs: Array, owners: Dictionary) -> GameState:
	AIPlayer.sorties = true
	var s := GameState.new(99)
	OfficerRules.setup(s)  # it steps out only in a game with hired commanders
	s.armies.clear()
	for spec in specs:
		var a := Army.new()
		a.id = spec[0]
		a.owner = spec[1]
		a.location = spec[2]
		var f := s.find_faction(a.owner)
		for type_id in spec[3]:
			a.units.append(Unit.new(TurnResolver.recruitable_type(f, type_id), f.id))
		s.armies.append(a)
	for pid in owners:
		s.find_province(pid).owner = owners[pid]
	for f in s.factions:
		f.gold = 0
	return s


## Two Clans armies: `small` tuskers at Greenglade, the big army at Stonegate; Rivermarch belongs to `river`.
func _two_armies(small: int, river: String = "kingdom") -> GameState:
	return _state([
		["kingdom-1", "kingdom", "crownkeep", _many("knights", 6)],
		["beasts-1", "beasts", "greenglade", _many("tuskers", small)],
		["beasts-2", "beasts", "stonegate", _many("war_bear", 14)],
	], {"rivermarch": river, "westwatch": "kingdom", "highcrag": "kingdom", "greenglade": "beasts", "stonegate": "beasts"})


func _plan(s: GameState, level: String = "normal") -> Dictionary:
	var ai := AIPlayer.new()
	var to := {}
	for o in ai.plan_orders(s, "kingdom", SeededRNG.new(7), level):
		if o is MoveOrder:
			to[o.army_id] = o.to
	return {"to": to, "notes": " ".join(ai.last_plan_notes())}


func test_the_garrison_steps_out_to_face_the_small_army() -> void:
	var p := _plan(_two_armies(1))
	assert_eq(p.to.get("kingdom-1", ""), "rivermarch", p.notes)
	assert_true(p.notes.contains("Marching out of Crownkeep to Rivermarch to face the enemy army at Greenglade"), p.notes)
	assert_false(p.notes.contains("Keeping the garrison"), p.notes)


func test_the_garrison_steps_out_to_win_land_back() -> void:
	var p := _plan(_two_armies(1, "beasts"))
	assert_eq(p.to.get("kingdom-1", ""), "rivermarch", p.notes)
	assert_true(p.notes.contains("to win it back"), p.notes)


func test_the_garrison_stays_when_it_could_be_beaten_outside() -> void:
	var p := _plan(_two_armies(14))
	assert_false(p.to.has("kingdom-1"), "%s %s" % [p.to, p.notes])
	assert_true(p.notes.contains("Keeping the garrison in Crownkeep"), p.notes)


func test_the_garrison_stays_when_an_army_could_reach_the_capital() -> void:
	var s := _two_armies(1)
	s.find_army("beasts-2").location = "westwatch"
	assert_ne(_plan(s).to.get("kingdom-1", ""), "rivermarch")


func test_a_game_without_hired_commanders_plays_as_before() -> void:
	var s := _two_armies(1)
	s.officers = false
	var p := _plan(s)
	assert_false(p.notes.contains("Marching out"), p.notes)
	assert_true(p.notes.contains("Keeping the garrison in Crownkeep"), p.notes)


func test_easy_and_the_switch_keep_the_garrison_in() -> void:
	assert_false(_plan(_two_armies(1), "easy").notes.contains("Marching out"))
	var s := _two_armies(1)
	AIPlayer.sorties = false
	var p := _plan(s)
	assert_false(p.to.has("kingdom-1"), p.notes)


## The scripted player the change is measured against: it takes land and never marches at a rival's army.
func test_the_grabber_never_marches_at_a_rival() -> void:
	var s := _two_armies(1, "")
	var grabber = Policies.make("grabber")
	grabber.configure(1, 1)
	for o in grabber.orders(s, "beasts", SeededRNG.new(3)):
		if o is MoveOrder:
			assert_true(Policies.Grabber.rivals_at(s, o.to, "beasts").is_empty(), o.describe())


## The bench's other side: a computer that never steps out, without switching it off for whoever it plays against.
func test_the_stay_home_policy_leaves_the_switch_as_it_was() -> void:
	var s := _two_armies(1)
	var home = Policies.make("ai_home")
	home.configure(1, 0)
	assert_false(home.orders(s, "kingdom", SeededRNG.new(7)).any(func(o): return o is MoveOrder and o.army_id == "kingdom-1" and o.to == "rivermarch"))
	assert_true(AIPlayer.sorties)
