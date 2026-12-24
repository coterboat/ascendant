extends "res://tests/test_case.gd"
## What round 4's fresh players met (docs/cloud-run-1223-players.md): the pickers that are off by default, each switched on.

const CROWN := "kingdom"


func _tracks() -> GameState:
	var errors := []
	var s := GameState.create(11, [CROWN, "beasts"], {"rulers": true, "paths": true, "magic": true, "sieges": true, "deep_research": true,
		"oath_track": true}, {}, errors)
	assert_eq(errors, [], "fixture")
	assert_true(DeepResearch.is_tracks(s, CROWN), "fixture: two tracks")
	return s


## All three setups: "Ascension: I Needs Rulers.and alone does not win."
func test_the_ending_pickers_hover_is_whole_sentences() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var tip := screen.ending_picker.tooltip_text.replace("\n", " ")
	assert_true(tip.contains("Ascension (needs Rulers): land alone does not win."), tip)
	screen.free()


## The Crown and the Clans: "+1 morale, not a commander's +2", then "Leads 3 units, +2 morale".
func test_a_casters_hire_line_says_the_morale_it_gives() -> void:
	for fid in OfficerData.CASTERS:
		var ut: UnitType = OfficerRules.make_types(String(fid), true).filter(func(t): return OfficerRules.is_caster(t))[0]
		assert_true(RecruitSection.hire_line(ut).contains("+%d morale while" % OfficerData.CASTER_MORALE), RecruitSection.hire_line(ut))


## The Crown: "Oath of the Writ: 0 of 40, done turn 8" over "Fealty: 3 of 13".
func test_an_oath_paid_in_deeds_is_never_counted_in_research() -> void:
	var s := _tracks()
	var road: Dictionary = DeepResearch.tree(CROWN).roads[0]
	var oath := String(road.nodes.filter(func(n): return String(n.step) == DeepPathData.OATH)[0].id)
	s = AscensionRules.with_nodes(s, CROWN, [String(road.nodes[0].id)])
	s.find_faction(CROWN).renown = 3
	var orders := [ResearchOrder.new(oath)]
	assert_ne(String(PathView.sidebar(s, CROWN, orders).target), oath, "it is no research")
	var col := DeepResearch.oath_column(PathView.view_state(s, CROWN, orders), CROWN)
	assert_eq(int(col.held), 3, "what it counts is what the deeds earned")
	assert_true(col.steps.any(func(st): return String(st.state) == "chosen" or String(st.state) == "ready"), "and it is the one chosen: %s" % str(col.steps))


## The Crown: every spell read "Closed for the rest of the game" and, under it, "research that"; and "Needs any 0 ordinary nodes".
func test_a_game_of_roads_never_says_closed_or_needs_nothing() -> void:
	var s := _tracks()
	for row in PathView.deep_rows(s, CROWN, [], true):
		for c in row.cards:
			assert_false(String(c.state_line).contains("any 0"), "%s: %s" % [c.name, c.state_line])
	var spell := PathView._card(s, CROWN, "sunlance")
	assert_eq(String(spell.state), AscensionRules.CLOSED, "fixture")
	assert_false(String(spell.state_line).contains("Closed"), String(spell.state_line))


## The Clans, turn 7: "about 10 (8-12) at Crownkeep" on the card and "≈13" on the map, which counted the three leaders too.
func test_a_glimpsed_dangers_count_names_its_leaders() -> void:
	var s := GameState.new(5)
	assert_true(s.setup_rulers(), "fixture")
	var foe: Army = s.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	foe.location = "stonegate"
	for i in 6:
		foe.units.append(Unit.new(foe.units[0].type, "beasts"))
	assert_true(s.setup_fog(), "fixture")
	var view := GameSession.new(s, [CROWN, "beasts"], 21).state_for(CROWN)
	var led := view.armies.filter(func(a): return a.owner == "beasts" and a.location == "stonegate" and a.commander != null).size()
	var level := String(view.armies.filter(func(a): return a.owner == "beasts" and a.location == "stonegate")[0].seen.get("level", "")) \
		if view.armies.any(func(a): return a.owner == "beasts" and a.location == "stonegate") else ""
	if level == FogRules.GLIMPSE and led > 0:
		assert_true(Forecast._foes_brief(view, "beasts", "stonegate", "Stonegate").contains("leader"), Forecast._foes_brief(view, "beasts", "stonegate", "Stonegate"))
	else:
		assert_true(false, "fixture: a glimpsed, led army (level %s, leaders %d)" % [level, led])


## The Candlewake, turn 9: a warning for one army ("likely loss 1/24 if the Clans' ~3 come too") went when a second joined it, for at the rounded
## numbers the two still won with the neighbours come. At the most that was glimpsed they lost, and they did: all 13.
func test_neighbours_are_tested_at_the_most_that_was_glimpsed() -> void:
	var found := false
	for mine_n in range(4, 22):
		var s := GameState.new(5)
		assert_true(s.setup_rulers(), "fixture")
		var foe: Army = s.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
		var kind: UnitType = foe.units[0].type
		foe.location = "stonegate"
		while foe.units.size() < 10:
			foe.units.append(Unit.new(kind, "beasts"))
		var mine: Army = s.find_army("kingdom-1")
		mine.location = "highcrag"
		while mine.units.size() < mine_n:
			mine.units.append(Unit.new(mine.units[0].type, CROWN))
		assert_true(s.setup_fog(), "fixture")
		var view := GameSession.new(s, [CROWN, "beasts"], 21).state_for(CROWN)
		var c := OrdersController.new(view, CROWN)
		var plain := Forecast.arrival_odds(view, CROWN, [mine.id], "westwatch")
		if not bool(plain.get("ok", false)) or Forecast.loss_risky(plain):
			continue
		var told := c.arrival_odds(mine.id, "westwatch")
		if int(told.get("top_count", 0)) > 0:
			found = true
			assert_true(Forecast.loss_risky(told), "the worse case is the one shown")
			assert_true(MoveGlance.arrivals_line(c, mine.id, "westwatch", {}).contains("up to %d in all" % int(told.top_count)), MoveGlance.arrivals_line(c, mine.id, "westwatch", {}))
			break
	assert_true(found, "some size wins at the rounded count and not at the most glimpsed")


func test_the_loser_is_not_told_the_enemy_broke() -> void:
	var report := {"winner_name": "Thornmane Clans", "sides": [{"name": "Candlewake"}, {"name": "Thornmane Clans"}]}
	assert_eq(BattleReportViewer.by_name("Thornmane Clans won after 4 rounds: the enemy broke and fled.", report),
		"Thornmane Clans won after 4 rounds: Candlewake broke and fled.")


## The Crown in rounds 2, 3 and 4: "the army marches without its Siege Ram unless you press +". It never did: the stepper is a split's. The rule,
## and the words that now say it.
func test_a_marching_army_takes_its_engines_and_its_card_says_so() -> void:
	const Fx := preload("res://tests/siege_fixtures.gd")
	var s := Fx.state([["kingdom-2", CROWN, "westwatch", Fx.units("knights", 9)]], {"westwatch": CROWN, "stonegate": CROWN})
	s.find_army("kingdom-2").engines = 2
	var g := GameSession.new(s, [CROWN, "beasts"], 21)
	assert_eq(g.queue_order(MoveOrder.new("kingdom-2", "stonegate")), "")
	assert_eq(g.end_turn(), "")
	assert_eq(g.begin_turn(), "")
	assert_eq(g.end_turn(), "")
	var after := g.state().find_army("kingdom-2")
	assert_true(after != null and after.location == "stonegate", "it marched")
	assert_eq(after.engines, 2, "with both engines, though nobody pressed +")
	var map: MapScreen = load("res://ui/map_screen.tscn").instantiate()
	map.set_state(g.state(), CROWN)
	map.select_army("kingdom-2")
	var found := map.find_children("EnginesLabel", "Label", true, false)
	if not found.is_empty():
		assert_true((found[0] as Label).text.begins_with("2 engines march with this army."), (found[0] as Label).text)
	map.free()


## "Swore no Oath", over a list with "Oath of the Writ (turn 6)"; and two researches listed twice.
func test_the_end_screen_knows_an_oath_of_the_roads() -> void:
	var s := _tracks()
	var road: Dictionary = DeepResearch.tree(CROWN).roads[0]
	var ids: Array = road.nodes.slice(0, 4).map(func(n): return String(n.id))
	s = AscensionRules.with_nodes(s, CROWN, ids)
	var line: Dictionary = PathView.victory_lines(s).filter(func(l): return l.faction == CROWN)[0]
	assert_false(String(line.full).contains("Swore no Oath"), String(line.full))
	assert_eq(String(line.full).count("(turn"), ids.size(), "each step once: %s" % line.full)


## The Crown: "clicking Research on Dawn Chapels un-chose the Oath". The Oath is paid in deeds, the research in points: one order of each a turn,
## each replacing only its own kind, through the order book, the resolver and a replay.
func test_two_tracks_take_an_oath_and_a_research_in_one_turn() -> void:
	var s := _tracks()
	var road: Dictionary = DeepResearch.tree(CROWN).roads[0]
	var oath := String(road.nodes.filter(func(n): return String(n.step) == DeepPathData.OATH)[0].id)
	var other := String(DeepResearch.tree(CROWN).roads[1].nodes[0].id)
	var third := String(DeepResearch.tree(CROWN).roads[2].nodes[0].id)
	s = AscensionRules.with_nodes(s, CROWN, [String(road.nodes[0].id)])
	var g := GameSession.new(s, [CROWN, "beasts"], 21)
	assert_eq(g.queue_research(oath), "")
	assert_eq(g.queue_research(other), "")
	var nodes := func() -> Array: return g.current_orders().filter(func(o): return o is ResearchOrder).map(func(o): return o.node_id)
	assert_eq(nodes.call(), [oath, other], "both stand")
	assert_eq(g.queue_research(third), "")
	assert_eq(nodes.call(), [oath, third], "a research replaces a research, not the Oath")
	var side := PathView.sidebar(g.state_for(CROWN), CROWN, g.current_orders())
	assert_eq(String(side.target), third, "the panel's research is the research")
	assert_eq(DeepResearch.oath_column(PathView.view_state(g.state_for(CROWN), CROWN, g.current_orders()), CROWN).steps.filter(func(st): return String(st.state) == "chosen" or String(st.state) == "ready").size(), 1,
		"and the Oath is chosen beside it")
	assert_eq(g.end_turn(), "")
	assert_eq(g.begin_turn(), "")
	assert_eq(g.end_turn(), "")
	var f := g._state.find_faction(CROWN)
	assert_eq(f.oath_target, oath, "the turn kept the Oath")
	assert_true(f.research_target == third or AscensionRules.has_node(g._state, CROWN, third), "and the research")
	assert_false(g.turn_report().get("events", []).any(func(e): return String(e.type) == "order_rejected"), "nothing refused")
	var again := GameSession.replay(JSON.parse_string(JSON.stringify(g.record())))
	assert_eq(again.errors, [], "it replays")
	assert_eq(JSON.stringify(again.state.to_dict()), JSON.stringify(g._state.to_dict()), "to the same game")


func test_only_an_oath_chosen_leaves_the_research_to_carry_on() -> void:
	var s := _tracks()
	var road: Dictionary = DeepResearch.tree(CROWN).roads[0]
	s = AscensionRules.with_nodes(s, CROWN, [String(road.nodes[0].id)])
	var g := GameSession.new(s, [CROWN, "beasts"], 21)
	var before := g.carried_research()
	assert_eq(g.queue_research(String(road.nodes[3].id)), "")
	assert_eq(g.carried_research(), before, "the chip's \"auto\" is what it was")
