extends "res://tests/test_case.gd"
## 12-23 (docs/cloud-run-1223-firstgame.md): the guided first games without their screens (FirstGameData, FirstGameSetup, GuideScript):
## - every line is short, every {name} in it is filled in, every page it links is in the Codex;
## - each step completes on its own action, whenever it is done; skipping any of them, or all, is safe; so is any order;
## - the boards are legal starts, differ from no rule, and stay out of the map picker.


func _start(scenario: String) -> GameSession:
	var config := FirstGameSetup.config(scenario)
	var errors := []
	var state := GameScreen.starting_state(config, errors)
	assert_eq(errors, [], "%s: a legal start" % scenario)
	var s := GameSession.new(state, config.players, int(config.seed), AutoBattleResolver.new(), config.ai)
	AISeat.new(s, int(config.seed)).play(s)  # a computer in the first seat gives its orders first
	return s


func _facts(s: GameSession, more: Dictionary = {}) -> Dictionary:
	var fid := s.current_player()
	var state := s.state_for(fid)
	var out := {"state": state, "board": RulerRules.state_after_orders(state, fid, s.current_orders()), "fid": fid, "turn": s.turn_number(),
		"orders": s.current_orders(), "events": s.turn_report_for(fid).get("events", []) if s.turn_number() > 1 else [], "did": {}}
	out.merge(more, true)
	return out


func _end_turn(s: GameSession, computer: AISeat) -> void:
	assert_eq(s.end_turn(), "", "the turn ends")
	computer.play(s)
	if not s.is_over() and s.is_computer_turn():
		computer.play(s)


# --- the words ---------------------------------------------------------------------------------------------

func test_every_line_is_short_linked_and_filled_in() -> void:
	for scenario in FirstGameData.SCENARIOS:
		var s := _start(scenario)
		var script_ := GuideScript.new(scenario)
		var ids := []
		assert_true(script_.steps().size() >= 4, "%s has steps" % scenario)
		for step in script_.steps():
			assert_false(ids.has(step.id), "%s: %s is there once" % [scenario, step.id])
			ids.append(step.id)
			for key in ["say", "more"]:
				var text := script_.words(step, _facts(s), key)
				assert_false(text.contains("{") or text.contains("}"), "%s.%s.%s has every name filled in: %s" % [scenario, step.id, key, text])
				assert_false(text.is_empty(), "%s.%s has its %s" % [scenario, step.id, key])
			assert_true(script_.words(step, _facts(s)).length() <= FirstGameData.MAX_SAY, "%s.%s is at most %d characters" % [scenario, step.id, FirstGameData.MAX_SAY])
			assert_true(RulesCodex.ENTRIES.has(String(step.get("codex", ""))), "%s.%s links a page the Codex has (%s)" % [scenario, step.id, step.get("codex", "")])
			for a in step.get("after", []):
				assert_true(ids.has(a), "%s.%s waits only for an earlier step (%s)" % [scenario, step.id, a])
			for p in script_.points(String(step.id), _facts(s)):
				assert_true(FirstGameData.POINTS.has(p[2]), "%s.%s: the pointer has words for %s" % [scenario, step.id, p[2]])
		for key in FirstGameData.IDLE:
			var idle := String(FirstGameData.IDLE[key]).format(script_.names(_facts(s)))
			assert_false(idle.contains("{"), "idle %s is filled in: %s" % [key, idle])
			assert_true(idle.length() <= FirstGameData.MAX_SAY, "idle %s is short" % key)
		assert_true(FirstGameData.WELCOME.has(scenario) and Array(FirstGameData.WELCOME[scenario].lines).size() <= Herald.MAX_LINES, "%s opens with one panel" % scenario)
	for fid in FactionData.ids():
		assert_true(FirstGameData.FAREWELL.factions.has(fid), "the farewell card has a word on %s" % fid)


# --- the boards ---------------------------------------------------------------------------------------------

func test_the_boards_are_starts_like_any_other_and_no_picker_offers_the_map() -> void:
	assert_true(MapRegistry.has(FirstGameData.MAP), "the map exists")
	assert_false(MapRegistry.ids().has(FirstGameData.MAP), "and no picker offers it")
	var row_ids := MapRegistry.provinces(FirstGameData.MAP).map(func(p): return String(p.id))
	assert_eq(MapRegistry.positions(FirstGameData.MAP).keys().size(), row_ids.size(), "every province has a place on it")
	for scenario in FirstGameData.SCENARIOS:
		var config := FirstGameSetup.config(scenario)
		assert_eq(FirstGameSetup.scenario_of_config(config), scenario)
		var s := _start(scenario)
		var human := String(FirstGameData.SCENARIOS[scenario].human)
		assert_eq(FirstGameSetup.scenario_of(s.state_for(human), [human]), scenario, "a running game knows its lesson")
		assert_eq(s.computer_seats().keys(), [String(FirstGameData.SCENARIOS[scenario].rival)], "one rival, the computer's")
		var plain := GameState.create(5, config.players, {"rulers": true, "officers": true}, {}, [], "")
		for f in plain.factions:
			var here := s.state().find_faction(f.id)
			for ut in f.unit_types:
				var same := TurnResolver.recruitable_type(here, ut.id)
				assert_true(same != null and [same.hp, same.attack, same.defense, same.morale, same.cost] == [ut.hp, ut.attack, ut.defense, ut.morale, ut.cost],
					"%s: %s is the unit it always is" % [scenario, ut.name])
	assert_eq(FirstGameSetup.scenario_of_config({"players": ["kingdom", "beasts"], "ai": {"beasts": "easy"}}), "", "any other game is not guided")
	assert_eq(FirstGameSetup.scenario_of(GameState.new(3), ["kingdom"]), "")


# --- the steps ---------------------------------------------------------------------------------------------

## The Crown's game played by hand, a step at a time: each is on the card when it should be, and its own action ticks it.
func test_each_step_of_the_first_game_completes_on_its_action() -> void:
	var s := _start("crown")
	var computer := AISeat.new(s, 1223)
	var g := GuideScript.new("crown")
	var at := func(more: Dictionary = {}) -> String:
		var f := _facts(s, more)
		g.note(f)
		return String(g.current(f).get("id", ""))
	assert_eq(at.call(), "read")
	assert_eq(at.call({"army": "beasts-1"}), "read", "a rival's army is not it")
	assert_eq(at.call({"army": "kingdom-1"}), "march")
	assert_eq(s.queue_move("kingdom-1", "millbrook"), "")
	assert_eq(at.call(), "seal")
	_end_turn(s, computer)
	assert_eq(at.call(), "result")
	assert_eq(at.call({"did": {"watched": true}}), "hire")
	assert_eq(s.queue_recruit("knight_captain"), "")
	assert_eq(at.call(), "recruit", "a commander is not a soldier")
	assert_eq(s.queue_recruit("spearmen"), "")
	assert_ne(at.call(), "recruit", "buying a unit ticks recruit")
	_end_turn(s, computer)
	at.call()
	assert_true(g.done.has("rest"), "a turn without a march mended the wounded, and that ticks rest")
	assert_eq(at.call(), "research")
	var nodes := AscensionRules.available_nodes(s.state(), "kingdom")
	assert_eq(s.queue_order(ResearchOrder.new(String(nodes[0]))), "")
	assert_eq(at.call(), "queue")
	assert_eq(s.queue_order(ResearchOrder.for_plan([nodes[0], nodes[1]])), "")
	assert_eq(at.call(), "gather")
	assert_eq(s.queue_move("kingdom-3", "millbrook"), "")
	assert_eq(at.call(), "guard", "with nobody left in the capital")
	assert_eq(s.queue_recruit("spearmen"), "")
	assert_ne(at.call(), "guard", "a recruit there guards it")
	assert_true(g.done.has("guard"))
	_end_turn(s, computer)
	assert_eq(at.call(), "split")
	assert_true(g.done.has("gather"), "the armies stand side by side")
	assert_eq(s.queue_order(MusterOrder.transfer("kingdom-3", "", [4, 5, 6])), "")
	# 12-30, the led march: the half nobody leads can't march, so the guide has it join the other leader before the fort
	assert_eq(at.call(), "merge")
	var f := _facts(s)
	assert_eq(GuideScript.joiner(f).id, "kingdom-5")
	assert_true(g.words(g.step("merge"), f).contains("The Crown's 5th has no leader, so it can't march."), g.words(g.step("merge"), f))
	assert_eq(s.queue_order(MusterOrder.merge("kingdom-5", "kingdom-1")), "")
	assert_eq(at.call(), "fort")
	for a in GuideScript._armies(_facts(s)):
		if a.location == "millbrook":
			assert_true(a.commander != null, "both are led")
			assert_eq(s.queue_move(a.id, "oldwatch"), "")
	assert_ne(at.call(), "fort", "everyone is on the way")
	_end_turn(s, computer)
	at.call()
	assert_true(g.done.has("fort"), "holding the fort ticks it")
	assert_true(g.done.has("merge"))
	assert_ne(at.call(), "merge")


## The last steps, on a board set for them.
func test_the_siege_and_the_win_tick() -> void:
	var s := _start("crown")
	var g := GuideScript.new("crown")
	for id in ["read", "march", "seal", "result", "recruit", "hire", "research", "queue", "rest", "split", "merge", "gather", "guard", "ruler"]:
		g.skip(id)
	var state := s.state()
	state.find_province("oldwatch").owner = "kingdom"
	state.armies.erase(state.garrison_at("oldwatch"))
	state.find_army("kingdom-1").location = "oldwatch"
	var f := {"state": state, "fid": "kingdom", "turn": 6, "orders": [], "events": []}
	g.note(f)
	assert_true(g.done.has("fort"))
	assert_eq(String(g.current(f).id), "advance")
	state.find_army("kingdom-1").location = "ashmoor"
	g.note(f)
	assert_eq(String(g.current(f).id), "siege")
	state.find_army("kingdom-1").location = "fangridge"
	state.find_army("kingdom-3").location = "fangridge"
	f.events = [{"type": "siege_started", "factions": ["kingdom", "beasts"], "provinces": ["fangridge"], "numbers": {}}]
	state.current_turn = 5
	state.find_province("fangridge").siege_since = 5
	g._storm_wins = 0.2  # the forecast, worked out for this camp
	g._odds_key = "6|kingdom-1,kingdom-3|6|0"
	g.note(f)
	assert_eq(g.current(f), {}, "a storm the forecast calls a loss is not advised")
	state.find_faction("kingdom").gold = 0
	assert_true(["wait", "camp", "ruler_too"].has(g.idle(f)), "the card says to hold the siege")
	var whole := {}
	for id in ["kingdom-1", "kingdom-3"]:
		whole[id] = state.find_army(id).units.duplicate()
		state.find_army(id).units.resize(1)
	f.turn = 7
	assert_eq(g.idle(f), "danger", "a camp the garrison would beat is warned of")
	for id in whole:
		state.find_army(id).units.assign(whole[id])
	f.turn = 6
	state.find_province("fangridge").walls = 0
	assert_eq(g.idle(f), "breach", "with the walls down the fight comes without an order")
	state.find_province("fangridge").walls = 1
	state.find_army("beasts-1").units.resize(1)
	g.note(f)
	assert_eq(String(g.current(f).id), "win")
	state.find_province("fangridge").owner = "kingdom"
	f["over"] = true
	g.note(f)
	assert_true(g.finished(), "taking the capital ends the lesson")
	assert_eq(g.current(f), {}, "and nothing more is asked")


## The Clans' lesson: the second pack joins the hunt, and the win that feeds them is said with its number.
func test_the_clans_steps_complete_on_their_actions() -> void:
	var s := _start("clans")
	var computer := AISeat.new(s, 1224)
	var g := GuideScript.new("clans")
	var at := func(more: Dictionary = {}) -> String:
		var f := _facts(s, more)
		g.note(f)
		return String(g.current(f).get("id", ""))
	assert_eq(at.call(), "read")
	assert_eq(at.call({"army": "beasts-1"}), "hunt")
	assert_eq(s.queue_move("beasts-1", "oldwatch"), "")
	assert_eq(at.call(), "pair")
	assert_eq(s.queue_move("beasts-3", "oldwatch"), "")
	assert_eq(at.call(), "seal")
	_end_turn(s, computer)
	assert_eq(at.call(), "feed")
	var fed: Dictionary = GuideScript.own_battle(_facts(s)).numbers.get("fed", {})
	assert_true(int(fed.get("healed", 0)) > 0, "the pack was hurt at the start, so the win fed it")
	assert_true(g.words(g.step("feed"), _facts(s)).contains(str(int(fed.healed))), "and the card says how much")
	assert_eq(s.queue_move("beasts-1", "millbrook"), "")
	assert_eq(at.call(), "feed", "one pack of the two is on its way: the other is still to send")
	assert_eq(s.queue_move("beasts-3", "millbrook"), "")
	assert_ne(at.call(), "feed")


## The Candlewake's: one led host, a win for the flame, the ruler beside it.
func test_the_candlewakes_steps_complete_on_their_actions() -> void:
	var s := _start("candlewake")
	var computer := AISeat.new(s, 1225)
	var g := GuideScript.new("candlewake")
	var at := func(more: Dictionary = {}) -> String:
		var f := _facts(s, more)
		g.note(f)
		return String(g.current(f).get("id", ""))
	assert_eq(at.call({"army": "candlewake-1"}), "merge")
	assert_eq(s.state().find_army("candlewake-3").flame, s.state().find_army("candlewake-1").flame, "so the merge costs no flame")
	assert_eq(GuideScript.joiner(_facts(s)).id, "candlewake-3", "the host without a leader joins the led one")
	assert_eq(s.queue_order(MusterOrder.merge("candlewake-3", "candlewake-1")), "")
	assert_eq(at.call(), "hunt")
	assert_eq(s.queue_move("candlewake-1", "oldwatch"), "")
	assert_eq(at.call(), "vigil")
	assert_eq(s.queue_move("candlewake-2", "oldwatch"), "")
	assert_eq(at.call(), "seal")
	_end_turn(s, computer)
	assert_eq(at.call(), "burn")
	var host := GuideScript.main_army(_facts(s))
	assert_eq(host.flame, 2, "the win fed the flame")
	assert_true(g.words(g.step("burn"), _facts(s)).contains("burns at 2"), "and the card says so")
	assert_true(g.words(g.step("burn"), _facts(s)).contains(FirstGameData.WAITING.harbour), "it stands in a fort of its own: nothing dims there")
	var open := _facts(s)
	open.state.find_army(host.id).location = "ashmoor"
	open.board = open.state
	assert_true(g.words(g.step("burn"), open).contains(FirstGameData.WAITING.open))
	open.state.find_army(host.id).location = "oldwatch"
	assert_eq(s.queue_move("candlewake-1", "millbrook"), "")
	assert_eq(at.call(), "burn", "the ruler is still to send")
	assert_eq(s.queue_move("candlewake-2", "millbrook"), "")
	assert_ne(at.call(), "burn")
	_end_turn(s, computer)
	assert_eq(at.call(), "siege")
	assert_eq(s.queue_move("candlewake-1", "crownkeep"), "")
	assert_eq(at.call(), "siege", "a camp's flame dims: the ruler is sent as well")
	assert_eq(String(g.points("siege", _facts(s))[0][0]), "army")
	assert_eq(s.queue_move("candlewake-2", "crownkeep"), "")
	assert_ne(at.call(), "siege")


func test_skipping_any_step_or_all_of_them_is_safe() -> void:
	for scenario in FirstGameData.SCENARIOS:
		var s := _start(scenario)
		var g := GuideScript.new(scenario)
		var f := _facts(s, {"turn": 9})
		for i in g.steps().size() + 3:
			var step := g.current(f)
			if step.is_empty():
				break
			var id := String(step.id)
			g.skip(id)
			assert_ne(String(g.current(f).get("id", "")), id, "%s: %s does not come back" % [scenario, id])
		assert_eq(g.current(f), {}, "%s: nothing is left to ask" % scenario)
		assert_false(g.idle_words(f).is_empty(), "%s: the card still names a goal" % scenario)
		g.skip("no such step")
		assert_false(g.skipped.has("no such step"))
		g = GuideScript.new(scenario)
		g.stopped = true
		assert_eq(g.current(f), {}, "stopped, it asks for nothing")
		g.note(_facts(s, {"army": GuideScript.main_army(f).id}))
		assert_true(g.done.has("read"), "and still sees what is done")


## The computer plays the person's seat: orders in no order the script expects. The guide never breaks, never names a step it can't
## show, and only ever ticks forward.
func test_any_order_of_play_is_safe_to_the_end() -> void:
	for scenario in FirstGameData.SCENARIOS:
		var config := FirstGameSetup.config(scenario)
		var human := String(FirstGameData.SCENARIOS[scenario].human)
		var s := GameSession.new(GameScreen.starting_state(config, []), config.players, 99, AutoBattleResolver.new(), config.ai)
		var computer := AISeat.new(s, 99)
		computer.play(s)
		var player := AIPlayer.new()
		var rng := SeededRNG.new(4)
		var g := GuideScript.new(scenario)
		while not s.is_over() and s.turns_played() < 14:
			for o in player.plan_orders(s.state_for(human), human, rng, "normal"):
				s.queue_order(o)
				var before := g.done.size()
				var f := _facts(s, {"army": GuideScript.main_army(_facts(s)).id if GuideScript.main_army(_facts(s)) != null else ""})
				g.note(f)
				assert_true(g.done.size() >= before)
				var step := g.current(f)
				var text := g.words(step, f) if not step.is_empty() else g.idle_words(f)
				assert_false(text.is_empty() or text.contains("{"), "%s turn %d: %s" % [scenario, s.turn_number(), text])
				g.points(String(step.get("id", "")), f)
			_end_turn(s, computer)
		assert_true(g.done.has("seal"), "%s was played" % scenario)


func test_the_guides_place_is_kept_and_put_back() -> void:
	var g := GuideScript.new("crown")
	g.done = {"read": true}
	g.skip("march")
	g.stopped = true
	var kept: Dictionary = str_to_var(var_to_str(g.to_dict()))
	var back := GuideScript.new("crown")
	back.restore(kept)
	assert_eq([back.done, back.skipped, back.stopped], [{"read": true}, {"march": true}, true])
	var other := GuideScript.new("clans")
	other.restore(kept)
	assert_eq(other.done, {}, "another game's guide does not take it")


# --- the first-time hints of a normal game -------------------------------------------------------------------

func test_each_first_time_hint_comes_when_it_first_matters_and_once() -> void:
	var never := func(_k: String): return false
	var state := GameState.create(5, ["kingdom", "beasts"], {"rulers": true, "paths": true, "sieges": true, "officers": true}, {}, [], "")
	assert_true(state.set_healing(MendData.default_rules()))
	var f := {"state": state, "fid": "kingdom", "turn": 2, "events": []}
	assert_eq(GuideHints.due(f, never), {}, "nothing matters yet")
	var army := state.find_army("kingdom-1")
	army.units[0].current_hp = 1
	army.units[1].current_hp = 1
	assert_eq(String(GuideHints.due(f, never).id), "wounded")
	assert_eq(GuideHints.due(f, func(k: String): return k == "first_wounded"), {}, "told once")
	for u in army.units:
		u.current_hp = u.type.hp
	while army.units.size() < 9:
		army.units.append(Unit.new(army.units[0].type, "kingdom"))
	assert_eq(String(GuideHints.due(f, never).id), "over_command")
	army.commander = null
	state.find_army("kingdom-2").location = "westwatch"  # the ruler does not lead it
	assert_eq(String(GuideHints.due(f, never).id), "over_unled")
	state.find_army("kingdom-2").location = army.location
	assert_eq(GuideHints.due(f, never), {}, "a ruler standing with them leads them: nobody is told to hire")
	state.find_army("kingdom-2").location = "westwatch"
	while army.units.size() > 3:
		army.units.pop_back()
	f.events = [{"type": "research_done", "factions": ["kingdom"], "numbers": {"node": "crown_drillyard"}}]
	var hint := GuideHints.due(f, never)
	assert_eq(String(hint.id), "queue_empty")
	assert_true(String(hint.text).contains(AscensionRules.node_name("crown_drillyard")), hint.text)
	state.find_faction("kingdom").research_queue = ["crown_charters"]
	assert_eq(GuideHints.due(f, never), {}, "with something queued there is nothing to say")


func test_one_setting_turns_every_hint_off() -> void:
	assert_true(GameSettings.hints_on())
	assert_eq(GameSettings.reset_hint("fog"), "")
	assert_false(GameSettings.hint_seen("fog"))
	assert_eq(GameSettings.set_hints_on(false), "")
	assert_false(GameSettings.hints_on())
	assert_true(GameSettings.hint_seen("fog"), "off, every one-time hint counts as seen")
	assert_eq(GameSettings.set_hints_on(true), "")
	assert_false(GameSettings.hint_seen("fog"), "on again, none was used up")
