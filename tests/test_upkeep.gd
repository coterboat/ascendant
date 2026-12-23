extends "res://tests/test_case.gd"
## 12-23, upkeep (rules/upkeep_rules.gd): a small army is free, a big one costs, never more than the turn's income; every screen's income is what is paid.

const CROWN := "kingdom"
const CLANS := "beasts"


func _game(upkeep: String, flags: Dictionary = {"sieges": true}) -> GameState:
	var errors := []
	var f := flags.duplicate()
	f["upkeep"] = upkeep
	var s := GameState.create(23, [CROWN, CLANS], f, {}, errors)
	assert_eq(errors, [])
	return s


## Fills the Crown's first army up to `n` fighters in all.
func _host(s: GameState, n: int) -> void:
	var a: Army = s.armies.filter(func(x): return x.owner == CROWN and x.ruler == null)[0]
	while UpkeepRules.fighters(s, CROWN) < n:
		a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(CROWN), "spearmen"), CROWN))
	while UpkeepRules.fighters(s, CROWN) > n:
		a.units.pop_back()


func test_the_three_shapes_cost_what_they_say() -> void:
	var s := _game("curve:20:10:2")
	for row in [[0, 0], [20, 0], [25, 1], [30, 2], [35, 4], [40, 6], [50, 12], [60, 20]]:
		assert_eq(UpkeepRules.cost(s, CROWN, row[0]), row[1], "curve at %d" % row[0])
	assert_true(UpkeepRules.rule_text(s.upkeep).contains("first 20 fighters are free. The next 10 cost 2 gold a turn, the 10 after that 4, then 6"), UpkeepRules.rule_text(s.upkeep))
	for n in 200:
		assert_true(UpkeepRules.cost(s, CROWN, n + 1) >= UpkeepRules.cost(s, CROWN, n), "never cheaper for more")
	s = _game("flat:10:4")
	assert_eq([UpkeepRules.cost(s, CROWN, 10), UpkeepRules.cost(s, CROWN, 14), UpkeepRules.cost(s, CROWN, 50)], [0, 1, 10])
	s = _game("land:10:4:2")
	var land := s.provinces.filter(func(p): return p.owner == CROWN).size()
	assert_eq(UpkeepRules.allowance(s, CROWN), 10 + 4 * land)
	assert_eq(UpkeepRules.cost(s, CROWN, 10 + 4 * land + 6), 3)


func test_by_worth_it_weighs_soldiers_by_their_price() -> void:
	var s := _game("worth:100:50:2")
	var spear := TurnResolver.recruitable_type(s.find_faction(CROWN), "spearmen")
	_host(s, 20)
	var worth := UpkeepRules.size(s, CROWN)
	var a: Army = s.armies.filter(func(x): return x.owner == CROWN and x.ruler == null)[0]
	assert_eq(worth, a.units.reduce(func(t, u): return t + u.type.cost, 0) + (a.commander.type.cost if a.commander != null else 0))
	assert_eq(UpkeepRules.weight(s, spear), spear.cost)
	for row in [[100, 0], [150, 2], [175, 4], [200, 6], [250, 12]]:
		assert_eq(UpkeepRules.cost(s, CROWN, row[0]), row[1], "worth %d" % row[0])
	assert_eq(int(TurnResolver.income_of(s, CROWN).gross) - int(TurnResolver.income_of(s, CROWN).total), mini(UpkeepRules.cost(s, CROWN, worth), int(TurnResolver.income_of(s, CROWN).gross)))
	s.find_faction(CROWN).gold = 100
	var orders := [RecruitOrder.new("spearmen"), RecruitOrder.new("knights")]
	var fc := Forecast.gold_after_recruits(s, CROWN, orders)
	assert_eq(TurnResolver.resolve(s, {CROWN: orders}, 5).new_state.find_faction(CROWN).gold, int(fc.gold_next_turn), "recruits count at their price")
	assert_true(UpkeepRules.rule_text(s.upkeep).contains("first 100 gold's worth"), UpkeepRules.rule_text(s.upkeep))


func test_it_comes_off_the_income_and_never_off_the_treasury() -> void:
	var s := _game("curve:4:5:1")
	_host(s, 12)
	var due := UpkeepRules.cost(s, CROWN, 12)
	assert_true(due > 0)
	var inc := TurnResolver.income_of(s, CROWN)
	assert_eq([int(inc.total), int(inc.modifiers.upkeep)], [int(inc.gross) - due, -due])
	assert_eq(int(inc.base) + inc.modifiers.values().reduce(func(t, v): return t + int(v), 0), int(inc.total))
	var before := s.find_faction(CROWN).gold
	var r := TurnResolver.resolve(s, {}, 5)
	assert_eq(r.new_state.find_faction(CROWN).gold, before + int(inc.total), "the income phase pays what the screens said")
	var line: String = r.events.filter(func(e): return e.type == "income" and e.factions[0] == CROWN)[0].text
	assert_true(line.contains("Upkeep took %d of the %d." % [due, int(inc.gross)]), line)
	assert_eq(int(Breakdown.income(s, CROWN).total), int(inc.total))
	assert_true(Breakdown.income(s, CROWN).lines.any(func(l): return String(l.label) == "Upkeep" and int(l.value) == -due))
	# More than the income: nothing earned, nothing lost, nobody gone.
	_host(s, 150)
	r = TurnResolver.resolve(s, {}, 5)
	assert_eq(r.new_state.find_faction(CROWN).gold, before)
	assert_eq(UpkeepRules.fighters(r.new_state, CROWN), 150)
	var f := UpkeepRules.forecast(s, CROWN)
	assert_eq(f.paid, f.income)
	assert_true(String(f.text).contains("Nobody deserts"), f.text)


func test_the_gold_forecast_counts_the_recruits_it_pays_for() -> void:
	var s := _game("curve:4:2:3")
	_host(s, 8)
	s.find_faction(CROWN).gold = 100
	var orders := [RecruitOrder.new("spearmen"), RecruitOrder.new("spearmen")]
	var fc := Forecast.gold_after_recruits(s, CROWN, orders)
	var r := TurnResolver.resolve(s, {CROWN: orders}, 5)
	assert_eq(r.new_state.find_faction(CROWN).gold, int(fc.gold_next_turn))
	assert_eq(UpkeepRules.forecast(s, CROWN, 2).due, UpkeepRules.cost(s, CROWN, 10))
	assert_eq(UpkeepRules.forecast(s, CROWN, 0, 2).more, UpkeepRules.cost(s, CROWN, 10) - UpkeepRules.cost(s, CROWN, 8), "what two more would add")


func test_rulers_summons_and_a_game_without_it() -> void:
	var s := _game("", {"rulers": true, "paths": true, "sieges": true})
	assert_false(s.to_dict().has("upkeep"))
	assert_eq(int(TurnResolver.income_of(s, CROWN).total), int(TurnResolver.income_of(s, CROWN).gross))
	assert_eq(UpkeepRules.forecast(s, CROWN).due, 0)
	var armies := s.armies.filter(func(a): return a.owner == CROWN)
	assert_eq(UpkeepRules.fighters(s, CROWN), armies.reduce(func(t, a): return t + a.units.size() + (1 if a.commander != null else 0), 0), "the ruler isn't counted")
	assert_eq(GameState.from_dict(JSON.parse_string(JSON.stringify(_game("curve:20:10:2").to_dict()))).upkeep, "curve:20:10:2")
	var errors := []
	assert_true(GameState.create(1, [CROWN, CLANS], {"upkeep": "curve:20"}, {}, errors) == null and not errors.is_empty())
	assert_eq(UpkeepRules.parse("off"), "")
