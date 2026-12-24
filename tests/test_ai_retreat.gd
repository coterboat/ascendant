extends "res://tests/test_case.gd"
## An army that has to leave takes land on its way when that is as safe as the step back (AIPlayer._take_instead,
## docs/cloud-run-1223-ai.md). Twin Isle: a Crown band at Thornvale, a
## big Clans army next door at Greenglade. Highcrag (toward Crownkeep), Stonegate and Wildmoor are all out of its reach.

static var _shipped := AIPlayer.retreat_forward


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		AIPlayer.retreat_forward = _shipped


func _brain(wildmoor: String, officers: bool = true, second_foe: String = "") -> AIPlayer:
	var s := GameState.new(99)
	if officers:
		OfficerRules.setup(s)
	s.armies.clear()
	for p in s.provinces:
		if not p.is_capital:
			p.owner = "kingdom"
	s.find_province("greenglade").owner = "beasts"
	s.find_province("wildmoor").owner = wildmoor
	var specs := [["kingdom-1", "kingdom", "thornvale", "knights", 3], ["beasts-1", "beasts", "greenglade", "war_bear", 14]]
	if not second_foe.is_empty():
		specs.append(["beasts-2", "beasts", second_foe, "war_bear", 14])
	for spec in specs:
		var a := Army.new()
		a.id = spec[0]
		a.owner = spec[1]
		a.location = spec[2]
		for i in spec[4]:
			a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(a.owner), spec[3]), a.owner))
		s.armies.append(a)
	AIPlayer.retreat_forward = true
	var ai := AIPlayer.new()
	ai._begin(s, "kingdom", SeededRNG.new(3), "normal")
	return ai


func _step(ai: AIPlayer, claimed: Dictionary = {}) -> String:
	return ai._field_move(ai._free_groups()[0], false, "", "crownkeep", claimed)


func test_it_takes_rival_land_as_safe_as_the_way_back() -> void:
	var ai := _brain("beasts")
	assert_eq(_step(ai), "wildmoor")
	assert_true(ai._notes.any(func(n): return n.begins_with("Leaving Thornvale for Wildmoor")), str(ai._notes))
	AIPlayer.retreat_forward = false
	assert_eq(_step(ai), "highcrag", "off: the step nearer home, as before")


func test_otherwise_it_goes_home() -> void:
	assert_eq(_step(_brain("kingdom")), "highcrag", "nothing to take")
	assert_eq(_step(_brain("beasts"), {"wildmoor": true}), "highcrag", "another army of ours goes there")
	assert_eq(_step(_brain("beasts", true, "deepwood")), "highcrag", "a second army could reach it there")
	assert_eq(_step(_brain("beasts", false)), "highcrag", "a game without hired commanders plays as it was recorded")
