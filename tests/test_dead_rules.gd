extends "res://tests/test_case.gd"
## 12-22 (docs/cloud-run-1222-harvest.md): the harvest designs behind GameState.harvest (DeadData, DeadRules). Without one a game is as it
## ships and saves as it did; with one the living that fell lie where they fell, or rise at once, and who stands there next decides
## whether they rise, are buried or rot. Every number comes from the design's own row.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const FIELD := "thornvale"


func _game(harvest: String, flags: Dictionary = {"rulers": true}, builds: Dictionary = {WAKE: "ninth_chandlers_vigil"}) -> GameState:
	var errors := []
	var f := flags.duplicate()
	f["harvest"] = harvest
	var s := GameState.create(23, [CROWN, WAKE], f, builds, errors)
	assert_eq(errors, [], "the game builds")
	return s


func _army(s: GameState, owner: String, at: String, types: Array, flame: int = 2) -> Army:
	var f := s.find_faction(owner)
	var a := Army.new()
	a.id = s.new_army_id(owner)
	a.owner = owner
	a.location = at
	for type_id in types:
		var ut := TurnResolver.recruitable_type(f, String(type_id))
		if ut.is_commander:
			a.commander = Unit.new(ut, owner)
		else:
			a.units.append(Unit.new(ut, owner))
	if WickRules.carries_flame(a):
		a.flame = flame
	s.armies.append(a)
	return a


func _turn(s: GameState, orders: Dictionary = {}) -> Dictionary:
	var r := TurnResolver.resolve(s, orders, 5, StubBattleResolver.new())
	assert_true(r.new_state != null, "the turn resolves: %s" % [r.get("errors", [])])
	var errors := []
	assert_true(r.new_state.validate(errors), "the state after the turn validates: %s" % [errors])
	return r


func _of(r: Dictionary, type: String) -> Array:
	return r.events.filter(func(e): return String(e.type) == type)


## An open field with no fort, next to nobody's capital fight: neutral land in the middle of the map.
func _field(s: GameState) -> String:
	for p in s.provinces:
		if p.owner.is_empty() and not p.has_fort:
			return p.id
	return ""


func _pile(s: GameState, pid: String, n: int, turns: int = 4) -> void:
	s.dead[pid] = {"count": n, "until": MarkRules.end_clock(s) + turns}


func test_no_design_is_the_game_as_it_ships() -> void:
	var s := _game("")
	assert_false(DeadRules.on(s))
	var d := s.to_dict()
	assert_false(d.has("harvest") or d.has("dead"), "nothing new is saved")
	var pid := _field(s)
	_army(s, WAKE, pid, ["wickwardens", "wickwardens", "gleaners"])
	_army(s, CROWN, pid, ["spearmen"])
	var r := _turn(s)
	assert_true(r.new_state.dead.is_empty() and _of(r, "dead_lie").is_empty())


func test_a_crown_clans_game_never_takes_a_design() -> void:
	var errors := []
	var s := GameState.create(23, [CROWN, CLANS], {"rulers": true, "harvest": "unburied"}, {}, errors)
	assert_eq(errors, [])
	assert_eq(s.harvest, "")
	assert_false(s.to_dict().has("harvest"))


func test_an_unknown_design_is_refused_in_words() -> void:
	var errors := []
	assert_true(GameState.create(23, [CROWN, WAKE], {"harvest": "bones"}, {}, errors) == null)
	assert_true(String(errors[0]).contains("'bones'"), "%s" % [errors])


func test_a_save_keeps_the_design_and_the_dead_and_an_old_save_loads_without() -> void:
	var s := _game("unburied")
	_pile(s, _field(s), 7)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.harvest, "unburied")
	assert_eq(back.dead, s.dead)
	var old := _game("").to_dict()
	assert_eq(GameState.from_dict(old).harvest, "")
	var bad := s.to_dict()
	bad.dead[_field(s)] = {"count": 0, "until": 3}
	var errors := []
	assert_true(GameState.from_dict(bad, errors) == null and not errors.is_empty(), "an empty pile is no save of ours")


func test_only_the_living_that_fell_lie_there() -> void:
	var s := _game("unburied")
	var pid := _field(s)
	_army(s, WAKE, pid, ["wickwardens"])
	_army(s, CROWN, pid, ["spearmen", "spearmen", "knights", "knight_captain"])
	var r := _turn(s)
	var lie := _of(r, "dead_lie")
	if _of(r, "battle")[0].numbers.winner == WAKE:
		assert_eq(int(lie[0].numbers.count), 4, "three regulars and the commander")
	else:
		assert_eq(lie, [], "the Candlewake's own are spent wax: nothing lies there")
	var s2 := _game("unburied")
	_army(s2, WAKE, pid, ["hundred_wick", "hundred_wick", "hundred_wick", "gleaners"])
	_army(s2, CROWN, pid, ["spearmen", "spearmen"])
	var r2 := _turn(s2)
	assert_eq(String(_of(r2, "battle")[0].numbers.winner), WAKE)
	assert_eq(int(_of(r2, "dead_lie")[0].numbers.total), 2)
	assert_eq(DeadRules.count_at(r2.new_state, pid), 0 if not _of(r2, "harvest").is_empty() else 2)


func test_an_army_that_ends_its_turn_there_raises_up_to_the_limit_at_its_flame() -> void:
	var s := _game("unburied")
	var pid := _field(s)
	var a := _army(s, WAKE, pid, ["gleaners", "gleaners", "gleaners", "gleaners"], 3)
	_pile(s, pid, 10)
	var limit := DeadRules.raise_limit(s, pid)
	assert_eq(limit, int(DeadData.RULES.unburied.raise) + int(DeadData.RULES.unburied.levy), "Mother Tallow has no Harvest, but her preset holds Tallow Levy")
	var r := _turn(s)
	var after: Army = r.new_state.find_army(a.id)
	assert_eq(after.units.size(), 4 + limit)
	assert_eq(DeadRules.count_at(r.new_state, pid), 10 - limit)
	assert_eq(after.flame, 2, "waiting in the open cools it: the price of the dead")
	assert_true(String(_of(r, "harvest")[0].text).contains("still lie there"))


func test_the_wait_is_what_raises_them_under_a_quiet_rule() -> void:
	for id in DeadData.RULES:
		if not bool(DeadData.RULES[id].get("quiet", false)):
			continue
		var s := _game(id)
		var pid := _field(s)
		_army(s, WAKE, pid, ["hundred_wick", "hundred_wick", "hundred_wick", "gleaners"])
		_army(s, CROWN, pid, ["spearmen", "spearmen"])
		var r := _turn(s)
		assert_eq(_of(r, "harvest"), [], "%s: none rise in the battle's turn" % id)
		assert_eq(DeadRules.count_at(r.new_state, pid), 2)
		assert_eq(int(_of(_turn(r.new_state), "harvest")[0].numbers.count), 2, "%s: the army that stays raises them" % id)


func test_tallow_levy_raises_one_more_where_wickwardens_can_t_be_bought() -> void:
	for id in ["unburied", "procession"]:
		var with := _game(id)  # the Vigil's preset holds it
		var without := _game(id, {"rulers": true}, {WAKE: {"ruler": "mother_tallow", "mandates": []}})
		var pid := _field(with)
		assert_eq(DeadRules.raise_limit(with, pid), DeadRules.raise_limit(without, pid) + int(DeadData.RULES[id].levy), id)
		RulesCodex.shown_harvest = id
		assert_true(String(RulerRules.mandate_data("tallow_levy").effect).contains("more of the unburied"))
		assert_true(RulesCodex.text("mandate_tallow_levy").contains("more of the unburied"))
		RulesCodex.shown_harvest = ""
	assert_true(String(RulerRules.mandate_data("tallow_levy").effect).contains("cost 5 gold"))


func test_half_death_raises_more_where_it_stands() -> void:
	var s := _game("unburied", {"rulers": true}, {WAKE: "the_long_procession"})
	var pid := _field(s)
	var base := DeadRules.raise_limit(s, pid)
	RulerRules.ruler_army(s, WAKE).location = pid
	var more := int(DeadData.RULES.unburied.ruler_raise[RulerRules.ability_rank(s.find_faction(WAKE).kept_power) - 1])
	assert_true(more > 0)
	assert_eq(DeadRules.raise_limit(s, pid), base + more)


func test_a_rival_buries_them_by_standing_there_a_turn_without_a_battle() -> void:
	var s := _game("unburied")
	var pid := _field(s)
	_army(s, CROWN, pid, ["spearmen"])
	_pile(s, pid, 6)
	var r := _turn(s)
	assert_eq(DeadRules.count_at(r.new_state, pid), 0)
	assert_eq(int(_of(r, "dead_buried")[0].numbers.count), 6)
	assert_eq(_of(r, "dead_buried")[0].factions, [CROWN])
	assert_eq(_of(r, "harvest"), [])


func test_they_fade_everywhere_your_own_wake_too() -> void:
	var s := _game("unburied")
	var pid := _field(s)
	var home := s.find_faction(WAKE).capital
	for a in s.armies.filter(func(x): return x.owner == WAKE):
		a.location = _neighbour_other(s, home)
	_pile(s, pid, 5, 1)
	_pile(s, home, 5, 1)
	var r := _turn(s)
	assert_eq(DeadRules.count_at(r.new_state, pid), 5, "one more turn")
	var r2 := _turn(r.new_state)
	assert_true(r2.new_state.dead.is_empty(), "gone in the open and in Deep Wake alike")


func test_each_body_costs_gold_and_only_as_many_rise_as_you_can_pay() -> void:
	for id in ["unburied", "procession"]:
		var s := _game(id)
		var pid := _field(s)
		_army(s, WAKE, pid, ["gleaners", "gleaners", "gleaners", "gleaners"])
		_pile(s, pid, 10)
		var each := DeadRules.body_cost(s)
		assert_true(each > 0, id)
		s.find_faction(WAKE).gold = 2 * each + 1
		var r := _turn(s)
		var h: Dictionary = _of(r, "harvest")[0]
		assert_eq([int(h.numbers.count), int(h.numbers.gold)], [2, 2 * each])
		assert_eq(DeadRules.count_at(r.new_state, pid), 8)
		assert_true(DeadRules.stay_words(s, s.armies.back()).contains("gold"))


func test_dearer_as_you_grow_the_whole_host_sets_one_price_and_the_plan_says_it() -> void:
	var s := _game("procession_dear")
	var pid := _field(s)
	var army := []
	for i in 20:
		army.append("hundred_wick" if i % 2 == 0 else "gleaners")
	var a := _army(s, WAKE, pid, army)
	_pile(s, pid, 12)
	var each := DeadRules.body_cost(s)
	assert_eq(each, 4 + DeadRules.host(s) / 10)
	assert_true(each > 4 and DeadRules.host(s) > 20, "everyone counts, the capital's too")
	var up := DeadRules.raise_limit(s, pid)
	s.find_faction(WAKE).gold = up * each
	var plan := DeadRules.plan_words(s, WAKE, [], up * each - 22)  # a Hundred-Wick bought first
	assert_true(plan.contains("for %d gold (%d each, host of %d)" % [up * each, each, DeadRules.host(s)]), plan)
	assert_true(plan.contains("raises only %d" % ((up * each - 22) / each)), "the Hundred-Wick or the dead: " + plan)
	# A split doesn't make it cheaper, and the turn pays the price it began with.
	var small := MusterOrder.new(MusterOrder.TRANSFER, a.id, "", [0, 1, 2, 3])
	assert_eq(DeadRules.body_cost(MusterRules.project(s, WAKE, [small])), each)
	var r := _turn(s, {WAKE: [RecruitOrder.new("hundred_wick")]})
	var rose := (up * each - 22) / each
	assert_eq([int(_of(r, "harvest")[0].numbers.count), int(_of(r, "harvest")[0].numbers.gold)], [rose, rose * each])
	RulesCodex.shown_harvest = "procession_dear"
	assert_true(RulesCodex.text("the_dead").contains("1 more for every 10 fighters"))
	RulesCodex.shown_harvest = ""
	assert_true(DeadRules.primer_text(s, true).contains("Each costs 4 gold, and 1 more for every 10 fighters"))


func test_the_computer_keeps_no_gold_back_for_a_body_dearer_than_a_soldier() -> void:
	var s := _game("procession_dear")
	var ai := AIPlayer.new()
	ai._state = s
	var w: AIWick = ai._wick
	w.ai = ai
	w.on = true
	assert_true(w.risen_worth() <= AIWick.RISEN_WORTH)
	_army(s, WAKE, _field(s), range(60).map(func(_i): return "gleaners"))
	assert_true(DeadRules.body_cost(s) > AIWick.DEAD_KEEP_BACK)
	assert_eq(w.dead_gold(), 0)
	s.harvest = "procession"
	assert_eq(w.risen_worth(), AIWick.RISEN_WORTH, "the plain Procession plays as measured")
	w.ai = null  # the two hold each other


func _neighbour_other(s: GameState, pid: String) -> String:
	return s.find_province(pid).neighbors[0]


func test_the_reaping_raises_one_for_every_few_dead_at_once() -> void:
	var s := _game("reaping")
	var pid := _field(s)
	var a := _army(s, WAKE, pid, ["hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick"])
	_army(s, CROWN, pid, ["spearmen", "spearmen", "spearmen", "spearmen", "spearmen", "spearmen"])
	var r := _turn(s)
	assert_eq(String(_of(r, "battle")[0].numbers.winner), WAKE)
	assert_eq(int(_of(r, "harvest")[0].numbers.count), 6 / int(DeadData.RULES.reaping.per))
	assert_true(r.new_state.dead.is_empty(), "nothing is left on the land")
	assert_true(r.new_state.find_army(a.id) != null)


## 12-23: the Taken Field pays for a win over a rival on land that isn't theirs, whoever leads, and leaves Half-Death's own Harvest alone.
func test_the_taken_field_pays_only_for_a_rival_beaten_abroad() -> void:
	var giants := ["hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick"]
	var dead := ["spearmen", "spearmen", "spearmen", "spearmen", "spearmen", "spearmen", "spearmen", "spearmen", "spearmen"]
	var per := int(DeadData.RULES.taken.per)
	for land in ["neutral", "theirs", "own"]:
		var s := _game("taken")
		var pid := _field(s)
		if land != "neutral":
			s.find_province(pid).owner = CROWN if land == "theirs" else WAKE
		var a := _army(s, WAKE, pid, giants)
		_army(s, CROWN, pid, dead)
		var r := _turn(s)
		assert_eq(String(_of(r, "battle")[0].numbers.winner), WAKE, land)
		var rose := _of(r, "harvest")
		if land == "own":
			assert_eq(rose, [], "a battle on their own land raises none")
			continue
		assert_eq(int(rose[0].numbers.count), 9 / per, land)
		assert_eq(r.new_state.find_army(a.id).units.filter(func(u): return u.type.id == "wickwardens").size(), 9 / per, "they join the army that won")
		assert_true(r.new_state.dead.is_empty())
	# A Free Hold's garrison raises none.
	var h := _game("taken", {"rulers": true, "independents": true})
	var held: String = h.armies.filter(func(x): return x.owner == IndependentData.FACTION_ID)[0].location
	_army(h, WAKE, held, giants + giants)
	var g := _turn(h)
	assert_eq(String(_of(g, "battle")[0].numbers.winner), WAKE)
	assert_eq(_of(g, "harvest"), [], "nor does one against only a Free Hold")
	# Half-Death's own Harvest comes too, in the same battle.
	var led := _game("taken", {"rulers": true}, {WAKE: "harvest_moot"})
	var at := _field(led)
	RulerRules.ruler_army(led, WAKE).location = at
	_army(led, WAKE, at, giants)
	_army(led, CROWN, at, dead)
	var both := _of(_turn(led), "harvest")
	assert_eq(both.size(), 2, "Harvest and the Taken Field")
	assert_eq(both.map(func(e): return int(e.numbers.count)), [WickRules.harvest_count(led, WAKE, true), 9 / per])


func test_the_procession_can_t_buy_its_line_and_says_why() -> void:
	var s := _game("procession")
	s.find_faction(WAKE).gold = 500
	for id in DeadData.RULES.procession.no_buy:
		var check := TurnResolver.check_recruit(s, WAKE, RecruitOrder.new(String(id)), 500)
		assert_eq(String(check.code), "only_rises")
		assert_true(String(check.reason).contains("only rise"), check.reason)
	assert_eq(TurnResolver.check_recruit(s, WAKE, RecruitOrder.new("hundred_wick"), 500), {}, "gold still buys the great bodies")
	var bought := AIPlayer.new().plan_orders(s, WAKE, SeededRNG.new(7), "normal").filter(func(o): return o is RecruitOrder)
	assert_false(bought.is_empty(), "the computer still recruits")
	assert_false(bought.any(func(o): return DeadData.RULES.procession.no_buy.has(o.unit_type_id)))


func test_the_computer_stays_for_the_dead_when_nothing_better_calls() -> void:
	var s := _game("unburied")
	var home := s.find_faction(WAKE).capital
	var g := {"loc": home, "armies": s.armies.filter(func(a): return a.id == "candlewake-1")}
	_pile(s, home, 9)
	var ai := AIPlayer.new()
	ai._begin(s, WAKE, SeededRNG.new(3), "normal")
	g.armies = ai._mine.filter(func(a): return a.id == "candlewake-1")
	assert_eq(ai._wick.dead_step(g, 0.0), home, "it waits where they lie")
	assert_eq(ai._wick.dead_step(g, 50.0), "", "not when a better capture calls")


# --- what a player reads -----------------------------------------------------------------------------------

func test_the_forecast_says_how_many_rise_and_how_many_are_left() -> void:
	var s := _game("unburied")
	var pid := _field(s)
	var a := _army(s, WAKE, pid, ["gleaners", "gleaners", "gleaners", "gleaners"], 2)
	assert_false(WickRules.forecast_line(s, a, pid).contains("dead"), "nothing where none lie")
	_pile(s, pid, 10)
	var line := WickRules.forecast_line(s, a, pid)
	var limit := DeadRules.raise_limit(s, pid)
	assert_true(line.contains("10 dead lie at") and line.contains("%d of them rise" % limit) and line.contains("%d are left" % (10 - limit)), line)


func test_the_card_says_who_raises_and_who_buries() -> void:
	var s := _game("unburied")
	var pid := _field(s)
	_pile(s, pid, 10, 2)
	assert_true(DeadRules.province_text(s, pid, WAKE).contains("raises up to %d" % DeadRules.raise_limit(s, pid)))
	assert_true(DeadRules.province_text(s, pid, CROWN).contains("buries them all"))
	assert_true(DeadRules.province_text(s, pid, CROWN).contains("gone in 3 turns"), DeadRules.province_text(s, pid, CROWN))
	var chip := DeadChip.make(s, pid, CROWN)
	assert_eq(chip.label.text, "10 dead")
	assert_eq(chip.turns_left, 3)
	chip.free()
	assert_true(DeadChip.make(s, s.find_faction(CROWN).capital, CROWN) == null, "no chip where none lie")


func test_a_rival_s_view_shows_the_dead_as_the_truth_does() -> void:
	var s := _game("unburied", {"rulers": true, "fog": true})
	var pid := _field(s)
	_pile(s, pid, 10)
	var v: GameState = FogRules.view_state(s, CROWN)
	assert_eq(v.harvest, "unburied")
	assert_eq(v.dead, s.dead)


func test_the_words_of_a_design_show_only_in_its_game() -> void:
	assert_false(RulesCodex.shown_for("the_dead", [CROWN, WAKE]), "no page in the game as it ships")
	var plain := RulerRules.ability_text("half_death", 1)
	for id in DeadData.RULES:
		RulesCodex.shown_harvest = id
		assert_true(RulesCodex.shown_for("the_dead", [CROWN, WAKE]) and RulesCodex.text("the_dead").length() > 60, id)
		assert_true(RulesCodex.text("ability_harvest").contains("Half-Death"), id)
		assert_eq(RulerRules.ability_text("half_death", 1) == plain, bool(DeadData.RULES[id].get("beside", false)), "%s: Half-Death's words change unless its Harvest stays" % id)
		assert_false(RulerRules.ability_short("half_death", 4).is_empty())
		RulesCodex.shown_harvest = ""
	assert_eq(RulerRules.ability_text("half_death", 1), plain)
	assert_eq(DeadRules.codex_text("", "the_dead"), "")


func test_a_config_carries_the_design_into_the_game_and_back() -> void:
	var config := {"players": [CROWN, WAKE], "seed": 9, "rulers": true, "harvest": "unburied"}
	assert_eq(GameScreen.starting_state(config).harvest, "unburied")
	assert_eq(GameScreen.starting_state({"players": [CROWN, WAKE], "seed": 9}).harvest, "")
	assert_eq(GameScreen.starting_state({"players": [CROWN, CLANS], "seed": 9, "harvest": "unburied"}).harvest, "")


func test_one_in_three_rises_as_gleaners_under_the_procession() -> void:
	var s := _game("procession")
	var pid := _field(s)
	var a := _army(s, WAKE, pid, ["hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick"])
	_pile(s, pid, 10)
	s.find_faction(WAKE).gold = 100
	var up := DeadRules.raise_limit(s, pid)
	var r := _turn(s)
	var units: Array = r.new_state.find_army(a.id).units
	assert_eq(units.size(), 4 + up)
	assert_eq(units.filter(func(u): return u.type.id == "gleaners").size(), up / int(DeadData.RULES.procession.second.every))
	assert_eq(int(_of(r, "harvest")[0].numbers.count), up, "the count is everyone who rose")
	assert_true(String(_of(r, "harvest")[0].text).contains("as Gleaners"))
	assert_eq(DeadRules.seconds_of(_game("unburied"), 9), 0, "where Gleaners can be bought they don't rise")


func test_the_plan_says_what_rises_and_what_is_left_behind() -> void:
	var s := _game("procession")
	var pid := _field(s)
	var a := _army(s, WAKE, pid, ["hundred_wick", "hundred_wick", "hundred_wick", "hundred_wick"])
	assert_eq(DeadRules.plan_words(s, WAKE, []), "")
	_pile(s, pid, 10)
	var stay := DeadRules.plan_words(s, WAKE, [], 100)
	assert_true(stay.contains("%d at " % DeadRules.raise_limit(s, pid)) and stay.contains("gold"), stay)
	assert_true(DeadRules.plan_words(s, WAKE, [], 3).contains("raises only 0"))
	var go := DeadRules.plan_words(s, WAKE, [MoveOrder.new(a.id, s.find_province(pid).neighbors[0])])
	assert_true(go.contains("march away from the dead: 10 at"), go)
	assert_eq(DeadRules.plan_words(s, CROWN, []), "", "a rival's plan says nothing of it")
	# A split comes before the march: leave one fighter behind and the Plan counts one, not the army it came from (third player, turn 4).
	var parted := MusterRules.project(s, WAKE, [MusterOrder.new(MusterOrder.TRANSFER, a.id, "", [0, 1, 2])])
	var gone: Army = parted.armies.filter(func(x): return x.owner == WAKE and x.location == pid and x.id != a.id)[0]
	var split := DeadRules.plan_words(s, WAKE, [MusterOrder.new(MusterOrder.TRANSFER, a.id, "", [0, 1, 2]), MoveOrder.new(gone.id, s.find_province(pid).neighbors[0])])
	assert_true(split.contains("%d at " % DeadRules.raise_limit(s, pid, "", 1)) and DeadRules.raise_limit(s, pid, "", 1) < DeadRules.raise_limit(s, pid), split)


func test_the_page_on_fighting_them_tells_the_rule_in_play() -> void:
	RulesCodex.shown_harvest = ""
	assert_true(RulesCodex.text("fighting_the_candlewake").contains("when it wins in its own province (Harvest)"))
	for rule in DeadData.RULES:
		RulesCodex.shown_harvest = rule
		var t := RulesCodex.text("fighting_the_candlewake")
		assert_eq(t.contains("in its own province (Harvest)"), bool(DeadData.RULES[rule].get("beside", false)), rule)
		assert_eq(t.contains("bury them all"), DeadData.RULES[rule].has("lie"), rule)
	RulesCodex.shown_harvest = ""


func test_the_board_marks_a_raise_and_a_burial_from_the_report() -> void:
	var news := DeadRules.news([{"type": "harvest", "provinces": ["a"], "numbers": {"count": 4, "left": 2}},
		{"type": "dead_buried", "provinces": ["b"], "numbers": {"count": 9}}, {"type": "battle", "provinces": ["c"], "numbers": {}}])
	assert_eq(news, {"a": {"rose": 4}, "b": {"buried": 9}})
	for item in news.values():
		var chip := DeadChip.make_news(item)
		assert_true(chip.find_child("NewsLabel", true, false).text in ["4 rose", "9 buried"])
		chip.free()


func test_each_fighter_who_stays_raises_one() -> void:
	var s := _game("procession", {"rulers": true}, {WAKE: {"ruler": "mother_tallow", "mandates": []}})
	var pid := _field(s)
	var a := _army(s, WAKE, pid, ["hundred_wick"])
	_pile(s, pid, 10)
	s.find_faction(WAKE).gold = 100
	assert_true(DeadRules.stay_words(s, a).contains("1 of the 10 dead"), DeadRules.stay_words(s, a))
	assert_eq(int(_of(_turn(s), "harvest")[0].numbers.count), 1, "a scout left behind raises one")
	_army(s, WAKE, pid, ["hundred_wick", "hundred_wick"])
	assert_eq(int(_of(_turn(s), "harvest")[0].numbers.count), 3, "three who stay raise three")
	for i in 3:
		_army(s, WAKE, pid, ["hundred_wick", "hundred_wick"])
	assert_eq(int(_of(_turn(s), "harvest")[0].numbers.count), int(DeadData.RULES.procession.raise), "and never more than the rule's own number")
