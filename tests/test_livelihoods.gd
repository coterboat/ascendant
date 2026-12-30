extends "res://tests/test_case.gd"
## 12-30, livelihoods (rules/livelihood_rules.gd): the Clans are paid for what they take, the Crown for what it keeps. Off unless a game asks for it.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"


## Its own numbers, so that tuning LivelihoodRules.TRIAL doesn't change what these tests check.
const NUMBERS := "1:3:20:5:-3,-1,1,2,3"


func _game(rules: String = NUMBERS, seats: Array = [CROWN, CLANS]) -> GameState:
	var errors := []
	var s := GameState.create(23, seats, {"sieges": true, "rulers": true, "livelihoods": rules}, {}, errors)
	assert_eq(errors, [])
	return s


func _army(s: GameState, fid: String) -> Army:
	return s.armies.filter(func(a): return a.owner == fid and a.ruler == null and not a.units.is_empty())[0]


func _free(s: GameState) -> Province:
	return s.provinces.filter(func(p): return p.owner.is_empty() and p.income > 0)[0]


func _settled(s: GameState, p: Province) -> int:
	return LivelihoodRules.income_parts(s, p).reduce(func(t, m): return t + int(m.value), 0)


func test_a_rule_reads_or_is_refused() -> void:
	assert_eq(LivelihoodRules.parse("off"), "")
	assert_eq(LivelihoodRules.parse("on"), LivelihoodRules.TRIAL)
	for bad in ["1:3:20", "a:3:20:5:1", "1:3:20:0:1", "1:3:20:5:x", "-1:3:20:5:1"]:
		assert_eq(LivelihoodRules.parse(bad), null, bad)
	assert_true(LivelihoodRules.rule_text(NUMBERS).contains("3 turns' income from a rival"), LivelihoodRules.rule_text("on"))


func test_off_nothing_is_paid_or_saved() -> void:
	var s := _game("")
	assert_false(s.to_dict().has("livelihoods"))
	assert_eq(int(LivelihoodRules.plunder(s, CLANS, _free(s)).gold), 0)
	assert_eq(LivelihoodRules.spoils(s, CLANS, 500), 0)
	for p in s.provinces:
		assert_eq(LivelihoodRules.income_parts(s, p), [])


func test_a_save_keeps_its_own_numbers() -> void:
	var s := _game("2:4:10:3:-1,1")
	var back := GameState.from_dict(s.to_dict())
	assert_eq(back.livelihoods, "2:4:10:3:-1,1")
	assert_eq(int(LivelihoodRules.plunder(back, CLANS, _free(back)).gold), 2 * _free(back).income)


func test_the_clans_plunder_what_they_capture() -> void:
	var s := _game()
	var p := _free(s)
	assert_eq(int(LivelihoodRules.plunder(s, CLANS, p).gold), p.income)
	assert_eq(int(LivelihoodRules.plunder(s, CROWN, p).gold), 0, "only the Clans")
	p.owner = CROWN
	p.owned_since = 0
	assert_eq(int(LivelihoodRules.plunder(s, CLANS, p).gold), 3 * p.income, "a rival's land pays three times")


func test_trading_one_province_earns_nothing() -> void:
	var s := _game()
	var p := _free(s)
	p.owner = CROWN
	s.current_turn = 9
	p.owned_since = 8
	assert_eq(String(LivelihoodRules.plunder(s, CLANS, p).why), "fresh")
	assert_true(LivelihoodRules.forecast_text(s, CLANS, p).contains("nothing to plunder"))
	p.owned_since = 7
	assert_eq(int(LivelihoodRules.plunder(s, CLANS, p).gold), 3 * p.income)


## The whole turn: an army walks into empty rival land, the treasury gets exactly what the forecast and the event said.
func test_the_turn_pays_what_the_forecast_said() -> void:
	var s := _game()
	var army := _army(s, CLANS)
	var here := s.find_province(army.location)
	var p: Province = here.neighbors.map(func(id): return s.find_province(id)).filter(func(x): return x.owner != CLANS)[0]
	s.armies = s.armies.filter(func(a): return a.location != p.id)
	p.owner = CROWN
	p.owned_since = 0
	p.is_capital = false
	var order := MoveOrder.new(army.id, p.id)
	var said := String(Forecast.move(s, CLANS, order).text)
	var out := TurnResolver.resolve(s, {CLANS: [order]}, 5)
	var paid: Array = out.events.filter(func(e): return e.type == "plundered")
	assert_eq(paid.size(), 1)
	if paid.size() == 1:
		assert_eq(int(paid[0].numbers.gold), 3 * p.income)
		assert_eq(int(paid[0].numbers.gold_after) - int(paid[0].numbers.gold_before), 3 * p.income)
		assert_true(said.contains("plunder %d gold" % (3 * p.income)), said)


func test_a_won_battle_pays_a_fifth_of_the_beaten() -> void:
	var s := _game()
	assert_eq(LivelihoodRules.spoils(s, CLANS, 101), 20)
	assert_eq(LivelihoodRules.spoils(s, CROWN, 101), 0)
	var ours := _army(s, CLANS)
	var theirs := _army(s, CROWN)
	while ours.units.size() < 30:
		ours.units.append(Unit.new(ours.units[0].type, CLANS))
	var here := s.find_province(ours.location)
	var p: Province = here.neighbors.map(func(id): return s.find_province(id)).filter(func(x): return x.owner != CLANS)[0]
	s.armies = s.armies.filter(func(x): return x.location != p.id or x.ruler != null)
	if not s.armies.has(theirs):
		s.armies.append(theirs)
	theirs.location = p.id
	p.owner = CROWN
	p.has_fort = false
	p.fort_level = 0
	p.walls = 0
	var worth := LivelihoodRules.worth_of([theirs])
	var out := TurnResolver.resolve(s, {CLANS: [MoveOrder.new(ours.id, p.id)]}, 5)
	var fights: Array = out.events.filter(func(e): return e.type == "battle")
	assert_eq(fights.size(), 1, str(out.get("errors", [])) + str(out.events.map(func(e): return "%s: %s" % [e.type, e.text])).left(900))
	if fights.size() == 1:
		assert_eq(String(fights[0].numbers.winner), CLANS)
		assert_eq(int(fights[0].numbers.get("spoils", 0)), floori(worth / 5.0))
		assert_true(String(fights[0].text).contains("Spoils: "), String(fights[0].text))


func test_the_crowns_land_pays_more_the_longer_it_is_held() -> void:
	var s := _game()
	var p := _free(s)
	p.owner = CROWN
	p.owned_since = 1
	for row in [[0, -3], [4, -3], [5, -1], [10, 1], [15, 2], [20, 3], [50, 3]]:
		s.current_turn = row[0]
		assert_eq(_settled(s, p), row[1], "held %d turns" % row[0])
	var with := int(RulerRules.province_income_parts(s, p.id).total)
	s.livelihoods = ""
	assert_eq(with - int(RulerRules.province_income_parts(s, p.id).total), 3, "the province's own total has it")
	s.livelihoods = NUMBERS
	p.owned_since = 50
	assert_eq(_settled(s, p), -3, "lost and retaken, it begins again")
	p.owner = CLANS
	assert_eq(_settled(s, p), 0, "only the Crown")
	assert_eq(_settled(s, s.find_province(s.find_faction(CROWN).capital)), 0, "the capital is settled from the start")


func test_the_lines_add_up_to_the_income_paid() -> void:
	var s := _game()
	for i in 12:
		var before := TurnResolver.income_of(s, CROWN)
		var sum := int(before.base)
		for k in before.modifiers:
			sum += int(before.modifiers[k])
		assert_eq(int(before.total), sum, "turn %d" % i)
		s = TurnResolver.resolve(s, {}, 5 + i).new_state


func test_the_same_seed_plays_the_same_turn() -> void:
	var a := _game()
	var b := _game()
	for i in 4:
		a = TurnResolver.resolve(a, {}, 9 + i).new_state
		b = TurnResolver.resolve(b, {}, 9 + i).new_state
	assert_eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()))


func test_the_computers_raiders_are_recorded_as_aggressive() -> void:
	for row in [[NUMBERS, "aggressive"], ["", "normal"]]:
		var session := GameSession.new(_game(row[0]), [CROWN, CLANS], 23, null, {CROWN: "normal", CLANS: "normal"}, {CLANS: "normal"})
		assert_eq(session.setup_errors(), [])
		assert_eq(session.computer_temperament(CLANS), row[1], "the style its tag and its saves name")
		assert_eq(session.computer_temperament(CROWN), "normal")


func test_every_new_game_has_it_unless_turned_off() -> void:
	var screen: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	assert_eq(String(screen.config().get("livelihoods", "")), LivelihoodRules.TRIAL, "on from the start (Alex, 12-30)")
	screen.set_economy(false)
	assert_false(screen.config().has("livelihoods"), "same for all")
	screen.set_economy(true)
	screen.set_sieges(false)
	assert_false(screen.config().has("livelihoods"))
	assert_true(screen.economy_picker.disabled)
	screen.set_all_systems(false)
	assert_false(screen.config().has("livelihoods"), "the basic game has none")
	screen.prefill({"players": [CROWN, CLANS], "seed": 5, "sieges": true})
	assert_false(screen.config().has("livelihoods"), "a rematch of a game without it plays without it")
	screen.free()
	var quick := NewGameScreen.quick_start_config()
	assert_eq(String(quick.get("livelihoods", "")), LivelihoodRules.TRIAL, "Quick start too")
	assert_true(quick.get("deep_research", false) and quick.get("oath_track", false), "and on the trees the screen starts with")
	for scenario in FirstGameData.SCENARIOS:
		var lesson := FirstGameSetup.config(scenario)
		assert_eq(lesson.has("livelihoods"), lesson.get("sieges", false) == true, scenario)
