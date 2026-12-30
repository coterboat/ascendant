extends "res://tests/test_case.gd"
## 12-30, prosperity (rules/prosperity_rules.gd): the Crown builds the land, the Clans eat it. Alex: a raid "knocks it back a few steps", 5 goes to 3 and
## then down "every turn they hold it", "to a set limit".

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NUMBERS := "prosper:2:3:5:2:1:12:50:25:-3,-2,-1,1,2,3"


func _game(rules: String = NUMBERS, seats: Array = [CROWN, CLANS]) -> GameState:
	var errors := []
	var s := GameState.create(23, seats, {"sieges": true, "rulers": true, "livelihoods": rules}, {}, errors)
	assert_eq(errors, [])
	return s


func _free(s: GameState) -> Province:
	return s.provinces.filter(func(p): return p.owner.is_empty() and not p.is_capital)[0]


func _give(s: GameState, fid: String, prosperity: int, since: int = 1) -> Province:
	var p := _free(s)
	p.owner = fid
	p.owned_since = since
	p.prosperity = prosperity
	return p


func _part(s: GameState, p: Province, key: String) -> int:
	for m in RulerRules.province_income_parts(s, p.id).mods:
		if m.key == key:
			return int(m.value)
	return 0


## Plays the end of `n` turns of income, as the resolver does.
func _turns(s: GameState, n: int) -> void:
	for i in n:
		TurnResolver._income(s, [])
		s.current_turn += 1


func test_every_land_has_a_number_only_in_such_a_game() -> void:
	var s := _game()
	for p in s.provinces:
		assert_eq(p.prosperity, 5 if p.is_capital and not p.owner.is_empty() else 2, p.id)
	var before := _game(LivelihoodRules.BEFORE)
	for p in before.provinces:
		assert_eq(p.prosperity, -1, p.id)
		assert_false(p.to_dict(true).has("prosperity"), "a game without it saves as it did")
	assert_eq(ProsperityRules.income_parts(before, before.provinces[0]), [])


func test_bad_rules_are_refused() -> void:
	for bad in ["prosper:", "prosper:2:3", "prosper:9:3:5:2:1:12:50:25:0,1", "prosper:2:3:0:2:1:12:50:25:-3,-2,-1,1,2,3", "prosper:2:3:5:2:1:12:50:x:1,2,3,4"]:
		assert_eq(LivelihoodRules.parse(bad), null, bad)
	assert_eq(LivelihoodRules.parse(NUMBERS), NUMBERS)


func test_the_crown_builds_and_is_paid_by_the_point() -> void:
	var s := _game()
	var p := _give(s, CROWN, 2)
	for row in [[0, -1], [5, 1], [5, 2], [5, 3]]:
		_turns(s, row[0])
		assert_eq(_part(s, p, ProsperityRules.KEY_BUILD), row[1], "prosperity %d" % p.prosperity)
	assert_eq(p.prosperity, 5)
	_turns(s, 9)
	assert_eq(p.prosperity, 5, "the most")


func test_other_land_grows_only_so_far_and_pays_nothing_more() -> void:
	var s := _game(NUMBERS, [CROWN, WAKE])
	var theirs := _give(s, WAKE, 2)
	var nobodys := _free(s)
	_turns(s, 12)
	assert_eq([theirs.prosperity, nobodys.prosperity], [3, 3])
	assert_eq(ProsperityRules.income_parts(s, theirs), [])


func test_the_clans_eat_what_they_hold_down_to_the_floor() -> void:
	var s := _game()
	var p := _give(s, CROWN, 5)
	assert_eq(int(LivelihoodRules.plunder(s, CLANS, p).gold), 24, "two points at once")
	assert_true(LivelihoodRules.forecast_text(s, CLANS, p).contains("24 gold at once, and 24 more while you hold it"), LivelihoodRules.forecast_text(s, CLANS, p))
	assert_eq(ProsperityRules.whole_meal(s, p), 48)
	s.current_turn = 8
	p.owner = CLANS
	p.owned_since = 9
	ProsperityRules.taken(s, CLANS, p)
	assert_eq(p.prosperity, 3, "5 goes to 3")
	assert_eq(_part(s, p, ProsperityRules.KEY_FEED), 0, "not eaten twice in the turn it fell")
	_turns(s, 1)
	assert_eq(p.prosperity, 3)
	for want in [2, 1]:
		assert_eq(_part(s, p, ProsperityRules.KEY_FEED), 12)
		_turns(s, 1)
		assert_eq(p.prosperity, want)
	_turns(s, 3)
	assert_eq(p.prosperity, 1, "a set limit")
	assert_eq(_part(s, p, ProsperityRules.KEY_FEED), 0)
	assert_eq(_part(s, p, ProsperityRules.KEY_HOLD), floori(p.income / 2.0) - p.income, "some income, not much")
	p.owner = CROWN
	assert_eq(int(LivelihoodRules.plunder(s, CLANS, p).gold), 0)
	assert_true(LivelihoodRules.forecast_text(s, CLANS, p).contains("stripped"))


func test_land_changing_hands_keeps_what_is_left() -> void:
	var s := _game()
	var p := _give(s, CLANS, 1)
	p.tilled = 0
	p.owner = CROWN
	ProsperityRules.taken(s, CROWN, p)
	assert_eq(p.prosperity, 1, "the Crown doesn't harm it")
	_turns(s, 5)
	assert_eq(p.prosperity, 2, "and it grows again")


func test_own_capitals_are_left_alone_and_taken_ones_are_eaten() -> void:
	var s := _game()
	var home := s.find_province(s.find_faction(CLANS).capital)
	var gold := int(RulerRules.province_income_parts(s, home.id).total)
	_turns(s, 4)
	assert_eq([home.prosperity, int(RulerRules.province_income_parts(s, home.id).total)], [5, gold])
	assert_eq(ProsperityRules.income_parts(s, home), [])
	var other := s.find_province(s.find_faction(CROWN).capital)
	assert_eq(int(LivelihoodRules.plunder(s, CLANS, other).gold), 24)


func test_the_treasury_gets_what_the_lines_say_and_the_report_says_it() -> void:
	var s := _game()
	var p := _give(s, CLANS, 4)
	s.current_turn = 6
	var clans := s.find_faction(CLANS)
	var before := clans.gold
	var due := int(TurnResolver.income_of(s, CLANS).total)
	var events := []
	TurnResolver._income(s, events)
	assert_eq(clans.gold - before, due)
	var said := events.filter(func(e): return e.type == "prosperity" and e.factions == [CLANS])
	assert_eq(said.size(), 1)
	if said.size() == 1:
		assert_true(said[0].text.contains("for 12 gold") and said[0].text.contains("%s 4 → 3" % p.name), said[0].text)


func test_a_captured_province_pays_and_is_knocked_back_in_a_played_turn() -> void:
	var s := _game()
	var cap: String = s.find_faction(CLANS).capital
	var target := s.find_province(s.find_province(cap).neighbors[0])
	target.owner = CROWN
	target.owned_since = 1
	target.prosperity = 5
	s.current_turn = 6
	s.armies = s.armies.filter(func(a): return a.location != target.id)
	var army: Army = s.armies.filter(func(a): return a.owner == CLANS and a.location == cap)[0]
	var out := TurnResolver.resolve(s, {CLANS: [MoveOrder.new(army.id, target.id)]}, 9)
	var now: Province = out.new_state.find_province(target.id)
	assert_eq(now.owner, CLANS, str(out.get("errors", [])))
	assert_eq(now.prosperity, 3)
	var paid: Array = out.events.filter(func(e): return e.type == "plundered")
	assert_eq(paid.size(), 1)
	if paid.size() == 1:
		assert_eq([int(paid[0].numbers.gold), int(paid[0].numbers.from), int(paid[0].numbers.to)], [24, 5, 3])


func test_saves_copies_and_views_keep_it() -> void:
	var s := _game()
	var p := _give(s, CROWN, 4)
	p.tilled = 3
	s.current_turn = 4
	var errors := []
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), errors)
	assert_eq(errors, [])
	assert_eq([back.find_province(p.id).prosperity, back.find_province(p.id).tilled], [4, 3])
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(s.to_dict()))
	var fog := GameState.create(23, [CROWN, CLANS], {"sieges": true, "rulers": true, "fog": true, "livelihoods": NUMBERS}, {}, errors)
	var view := FogRules.view_state(fog, CLANS)
	for q in fog.provinces:
		assert_eq(view.find_province(q.id).prosperity, q.prosperity, "public")


func test_the_card_and_the_income_lens_show_it() -> void:
	var s := _game()
	var p := _give(s, CROWN, 4)
	assert_eq(ProsperityRules.card_text(s, p), "Prosperity: 4 of 5, grows in 5 turns")
	p.owner = CLANS
	assert_eq(ProsperityRules.card_text(s, p), "Prosperity: 4 of 5, being eaten")
	p.prosperity = 1
	assert_eq(ProsperityRules.card_text(s, p), "Prosperity: 1 of 5, stripped")
	p.owner = CROWN
	p.prosperity = 4
	assert_true(ProsperityRules.card_tip(s, p).contains("worth 36 gold"), ProsperityRules.card_tip(s, p))
	var e: Dictionary = MapLens.build("income", s, CROWN).entries[p.id]
	assert_eq([e.pips, e.pips_most], [4, 5])
	assert_eq(int(MapLens.build("income", _game(""), CROWN).entries[p.id].pips), -1)


## The computer: rich land draws the Clans, stripped land doesn't, and nobody else's plans know about it.
func test_the_computer_hunts_rich_land_and_leaves_stripped_land() -> void:
	var s := GameState.create(23, [CROWN, CLANS], {"sieges": true, "rulers": true, "paths": true, "livelihoods": NUMBERS}, {}, [])
	var p := _give(s, CROWN, 5)
	var ai := AIPlayer.new()
	ai._fid = CLANS
	ai._me = s.find_faction(CLANS)
	ai._state = s
	var rich := ai._capture_worth(p)
	p.prosperity = 1
	assert_true(rich >= ai._capture_worth(p) + 24.0, "half of the 48 gold there is to eat, at least")
	assert_false(ProsperityRules.is_stripped(s, p), "not theirs")
	p.owner = CLANS
	assert_true(ProsperityRules.is_stripped(s, p))
	p.prosperity = 2
	assert_false(ProsperityRules.is_stripped(s, p))
