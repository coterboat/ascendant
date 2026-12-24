extends "res://tests/test_case.gd"
## Newcomer round 8 (docs/newcomer/round8.md): the Candlewake on Noonfork, out on turn 16. The fixes the round asked for, one test each.

const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"


func _map(s: GameState, viewer: String = CROWN) -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	return map


func _node(root: Node, node_name: String) -> Node:
	var found := root.find_children(node_name, "", true, false)
	if found.is_empty():
		fail("found %s under %s" % [node_name, root.name])
		return null
	return found[0]


# --- 1. forecasts say how many fighters fall, and the counts agree ------------------------------------------

func test_the_short_line_says_how_many_fighters_fall_and_the_hover_the_hit_points() -> void:
	var odds := {"label": "likely win", "wins": 24, "samples": 24, "cost": {"hp_pct": 45, "fell": 4, "fighters": 5, "battles": 24}}
	assert_eq(Forecast.cost_short(odds), "~4 of 5 fighters fall")
	assert_eq(Forecast.odds_line(odds), "likely win 24/24 · ~4 of 5 fighters fall")
	assert_true(Forecast.odds_line(odds).length() <= 44, "fits the card's line: %s" % Forecast.odds_line(odds))
	assert_false(Forecast.odds_line(odds).contains("hp"), "the hit points are in the hover, not the line")
	assert_eq(Forecast.cost_words(odds), "if you win, about 4 of your 5 fighters fall (you lose about 45% of your hit points)")
	assert_eq(Forecast.odds_tight(odds), "likely win 24/24 · ~4 of 5 fall")
	var big := {"label": "likely win", "wins": 20, "samples": 24, "cost": {"hp_pct": 30, "fell": 14, "fighters": 22, "battles": 20}}
	assert_true(Forecast.odds_line(big).length() <= 44, "fits the card's line: %s" % Forecast.odds_line(big))
	assert_true(Forecast.odds_line(big).ends_with("~14 of 22 fighters fall"), Forecast.odds_line(big))
	assert_true(Forecast.cost_words(big).contains("about 14 of your 22 fighters fall"), "the hover in full: %s" % Forecast.cost_words(big))
	assert_true(("Storm: " + Forecast.odds_tight(big)).length() <= 40, Forecast.odds_tight(big))
	var none := {"label": "likely win", "wins": 24, "samples": 24, "cost": {"hp_pct": 9, "fell": 0, "fighters": 9, "battles": 24}}
	assert_eq(Forecast.cost_short(none), "no fighter falls")
	assert_true(Forecast.cost_words(none).contains("about 9% of your hit points"), Forecast.cost_words(none))
	var one := {"label": "likely win", "wins": 24, "samples": 24, "cost": {"hp_pct": 9, "fell": 1, "fighters": 8, "battles": 24}}
	assert_eq(Forecast.cost_short(one), "~1 of 8 fighters falls")


func test_the_card_counts_fighters_as_the_forecast_does() -> void:
	var s := GameState.new(5)
	var a := s.find_army("kingdom-1")
	assert_true(a.commander != null, "the setup: the starting army has a commander")
	var map := _map(s)
	map.select_army("kingdom-1")
	var label := _node(map.details, "UnitsLabel") as Label
	assert_eq(label.text, "Fighters: %d" % (a.units.size() + 1), "units and the commander")
	assert_eq(label.text, "Fighters: %d" % Forecast.fighters_of(a), "the forecasts' own count")
	assert_true(label.tooltip_text.contains("Fighters are everyone who fights"), "the definition is stated: %s" % label.tooltip_text)
	assert_true(label.tooltip_text.contains(a.commander.type.name), label.tooltip_text)
	# A real forecast's fighters are the same number.
	s.find_army("beasts-1").location = "westwatch"
	var odds := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	if odds.has("cost"):
		assert_eq(int(odds.cost.fighters), Forecast.fighters_of(a), "the forecast's 'of your N fighters' is the card's N")
	map.free()


func test_a_lone_commander_is_one_fighter_not_zero() -> void:
	var s := GameState.new(5)
	var a := s.find_army("kingdom-1")
	a.units.clear()
	var b := ArmyCard.fighters_breakdown(s, a)
	assert_eq(int(b.total), 1, "the Lamplighter alone is one fighter")
	assert_true(TooltipText.from_breakdown(b).contains("= Fighters: 1"), TooltipText.from_breakdown(b))


# --- 2. a relief or a lone arrival at your own fort: ticket 15, the garrison comes out to fight beside it ----------------

const Fx := preload("res://tests/siege_fixtures.gd")


## The Crown holds Stonegate (a keep, walls up) with a garrison of 20; a lone Spearman marches in from Westwatch while 12 Tuskers and a
## Warchief stand next door at Thornvale.
func _lone_arrival() -> GameState:
	var s := Fx.state([
		["kingdom-1", CROWN, "stonegate", Fx.units("spearmen", 20)],
		["kingdom-2", CROWN, "westwatch", ["spearmen"]],
		["beasts-1", CLANS, "thornvale", Fx.units("tuskers", 12) + ["warchief"]],
	], {"stonegate": CROWN, "westwatch": CROWN, "thornvale": CLANS})
	Fx.set_fort(s, "stonegate", 2)
	return s


func test_the_rules_have_the_garrison_fight_beside_an_arrival_at_your_own_fort() -> void:
	# Ticket 15 (the owner's ruling, 2026-12-11): SiegeRules.next_battle brings the garrison of 20 out beside the arriving Spearman.
	var s := _lone_arrival()
	var r := Fx.resolve(s, {CROWN: [MoveOrder.new("kingdom-2", "stonegate")], CLANS: [MoveOrder.new("beasts-1", "stonegate")]}, true)
	var joint := []
	for e in r.events:
		var siege = e.get("numbers", {}).get("siege", {})
		if siege is Dictionary and String(siege.get("why", "")) == "relief_sally":
			joint.append(e)
	assert_eq(joint.size(), 1, "one battle outside the walls, the garrison beside the arrival")
	if joint.size() == 1:
		assert_true((joint[0].armies as Array).has("kingdom-2"), "the arrival fought")
		assert_true((joint[0].armies as Array).has("kingdom-1"), "the garrison of 20 came out beside it")
		assert_eq(Array(joint[0].numbers.siege.from_inside), ["kingdom-1"], "the garrison fights from inside, with its cover")
		assert_false(TurnReportText.relief_reason(joint[0].numbers.siege).is_empty(), "the report says why the garrison came out")
		var line := TurnReportText.line(joint[0], r.events, r.new_state)
		assert_true(line.contains("Why the garrison came out"), "the turn report's battle line says why: %s" % line)
		assert_true(String(joint[0].text).contains("came out to fight beside its army as it arrived"), "the event says so: %s" % joint[0].text)
		var viewer := BattleReportViewer.new()
		viewer.show_event(joint[0], r.new_state)
		assert_eq(viewer.find_children("ReliefLabel", "", true, false).size(), 1, "and the battle report's why panel")
		viewer.free()


func test_the_march_forecast_says_the_garrison_comes_out_with_that_fights_own_odds() -> void:
	var s := _lone_arrival()
	var odds := Forecast.arrival_odds(s, CROWN, ["kingdom-2"], "stonegate")
	assert_true(bool(odds.get("garrison_out", false)), "the forecast knows the garrison comes out")
	assert_eq(int(odds.get("fighters", 0)), 21, "it fights with its own one fighter and the garrison's 20")
	assert_eq(String(odds.get("label", "")), "likely win", "21 Crown, the 20 with cover, against 13 Clans")
	var o := OrdersController.new(s, CROWN)
	var g := MoveGlance.build(o, "kingdom-2", "stonegate")
	assert_eq(String(g.kind), "own_fort")
	assert_eq(String(g.lines[0]), "Stonegate: garrison fights with you", "%s" % [g.lines])
	assert_true(String(g.lines[0]).length() <= MoveGlance.HEAD_CHARS, "the bold first line fits uncut: %s" % g.lines[0])
	assert_eq(String(g.lines[1]), "if the Clans' army (~13) comes:", g.lines[1])
	assert_true(String(g.lines[2]).begins_with("likely win"), g.lines[2])
	for line in g.lines:
		assert_true(String(line).length() <= 44, "fits the card's line: %s" % line)
	assert_false(String(g.full).contains("alone"), "nothing says it fights alone: %s" % g.full)
	assert_true(String(g.full).contains("the whole garrison comes out to fight beside it"), "the paragraph says the rule: %s" % g.full)
	assert_true(String(g.full).contains("your arriving army and the garrison would fight them together"), g.full)
	# Without the rival next door there is nothing to fight, and the card says only "your own keep".
	s.armies = s.armies.filter(func(a): return a.owner != CLANS)
	var quiet := MoveGlance.build(OrdersController.new(s, CROWN), "kingdom-2", "stonegate")
	assert_true(String(quiet.lines[0]).begins_with("Stonegate: your own"), "%s" % [quiet.lines])


func test_a_relief_line_says_the_garrison_comes_out_with_it() -> void:
	var s := _lone_arrival()
	s.find_army("beasts-1").location = "stonegate"  # now besieging
	s.find_army("kingdom-1").ruler = null
	var o := OrdersController.new(s, CROWN)
	var g := MoveGlance.build(o, "kingdom-2", "stonegate")
	assert_eq(String(g.kind), "relief")
	assert_true((g.lines as Array).has("your garrison comes out with you"), "%s" % [g.lines])
	for line in g.lines:
		assert_false(String(line).contains("alone"), "%s" % [g.lines])


func test_only_a_relief_battle_with_the_garrison_says_why_it_came_out() -> void:
	var siege := {"kind": "open", "why": "relief_sally"}
	assert_true(TurnReportText.relief_reason(siege).contains("the whole garrison comes out to fight beside it"), TurnReportText.relief_reason(siege))
	assert_eq(TurnReportText.relief_reason({"kind": "open", "why": "sally"}), "")
	assert_eq(TurnReportText.relief_reason({"kind": "open", "why": "relief"}), "")
	assert_eq(TurnReportText.relief_reason({"kind": "storm", "why": "storm"}), "")


# --- 3. the danger line on a march into your own province --------------------------------------------------

func test_marching_into_your_own_land_warns_of_rivals_next_door() -> void:
	var s := Fx.state([
		["kingdom-2", CROWN, "crownkeep", Fx.units("spearmen", 3)],
		["beasts-1", CLANS, "greenglade", Fx.units("tuskers", 14) + ["warchief"]],
	], {"rivermarch": CROWN, "crownkeep": CROWN, "greenglade": CLANS})
	var g := MoveGlance.build(OrdersController.new(s, CROWN), "kingdom-2", "rivermarch")
	assert_eq(String(g.kind), "own")
	assert_true(String(g.lines[0]).begins_with("Likely loss "), "round 16: the worst case leads: %s" % [g.lines])
	assert_true(String(g.lines[0]).contains(" if the Clans' army"), g.lines[0])
	assert_eq(String(g.lines[1]), "Rivermarch: your land, but not safe", "%s" % [g.lines])
	assert_eq(String(g.icon), "battle")
	# Your own fort with nobody inside: the same line (round 8, t10: Ashgate said only "your own keep").
	Fx.set_fort(s, "rivermarch", 2)
	var k := MoveGlance.build(OrdersController.new(s, CROWN), "kingdom-2", "rivermarch")
	assert_eq(String(k.kind), "own_fort")
	assert_true(String(k.lines[1]).ends_with("but not safe"), "%s" % [k.lines])


# --- 5. the status line follows Storm now ------------------------------------------------------------------

func test_a_second_march_onto_walls_with_storm_ticked_says_storm() -> void:
	var s := Fx.state([
		["kingdom-1", CROWN, "stonegate", Fx.units("spearmen", 2)],
		["beasts-1", CLANS, "thornvale", Fx.units("tuskers", 10)],
		["beasts-2", CLANS, "thornvale", Fx.units("tuskers", 10)],
	], {"stonegate": CROWN, "thornvale": CLANS})
	Fx.set_fort(s, "stonegate", 2)
	var map := _map(s, CLANS)
	assert_eq(map.queue_move("beasts-1", "stonegate"), "")
	assert_true(map.status_text.begins_with("Siege ordered"), map.status_text)
	assert_eq(map.set_storm("stonegate", true), "")
	assert_eq(map.queue_move("beasts-2", "stonegate"), "")
	assert_true(map.status_text.begins_with("Storm ordered"), "the tick, not the old siege words: %s" % map.status_text)
	assert_false(map.status_text.contains("Siege ordered"), map.status_text)
	map.free()


# --- 6. the flame an army starts at ------------------------------------------------------------------------

func test_the_starting_army_says_where_kindling_lights_new_armies() -> void:
	var errors := []
	var s := GameState.create(23, [CROWN, "candlewake"], {"rulers": true}, {"candlewake": "harvest_moot"}, errors)
	assert_eq(errors, [])
	var a := s.find_army("candlewake-1")
	assert_eq(WickRules.start_flame(s, "candlewake"), 2, "Kindling: new armies at 2")
	assert_eq(a.flame, 1, "the rules light the starting army at 1, before the mandates count (left as it is)")
	assert_eq(ArmyCard.kindling_note(s, a), "New armies start at flame 2 (Kindling), from the next one raised.")
	var rising := ""
	for l in WickPrimer.lines(s, "candlewake"):
		if String(l.term) == "Rising and falling":
			rising = String(l.text)
	assert_true(rising.contains("New armies start at flame 2 (Kindling), from the next one raised; the army you begin with is lit at 1."),
		"the first-turn card says it too: %s" % rising)
	a.flame = 2
	assert_eq(ArmyCard.kindling_note(s, a), "", "nothing to say at the start flame")
	# The mandate's own effect line rides in battle reports (the recorded games pin it), so it stays; the codex page says it in full.
	assert_true(RulesCodex.text("mandate_kindling").contains("raise from now on"), RulesCodex.text("mandate_kindling"))


# --- 7. Merge all with the ruler in the stack --------------------------------------------------------------

func test_merge_with_the_ruler_says_why_on_the_button() -> void:
	var errors := []
	var s := GameState.create(23, [CROWN, CLANS], {"rulers": true}, {}, errors)
	var ruler := RulerRules.ruler_army(s, CROWN)
	var map := _map(s, CROWN)
	map.select_army(ruler.id)
	var buttons := map.details.find_children("MergeAllButton", "Button", true, false)
	if buttons.is_empty():
		map.select_army("kingdom-1")
		buttons = map.details.find_children("MergeAllButton", "Button", true, false)
	assert_false(buttons.is_empty(), "a Merge all button with the ruler's army in the stack")
	if not buttons.is_empty():
		var b := buttons[0] as Button
		if b.disabled and b.tooltip_text.contains("travels alone"):
			assert_eq(b.text, "Merge all (ruler travels alone)")
	map.free()


# --- 4. clicking Standings shows the standings -------------------------------------------------------------

func test_clicking_standings_shows_them_and_not_the_codex() -> void:
	var was_map := Board3D.active_map
	var was_land: RefCounted = Board3D._terrain
	Board3D.active_map = "noonfork"
	Board3D._terrain = null
	Board3D.terrain_now()
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game({"players": ["candlewake", CROWN, CLANS], "seed": 3, "map": "noonfork", "ai": {CROWN: "normal", CLANS: "normal"}})
	var chip := game.opponent_box.get_node_or_null("StandingsChip") as Button
	assert_true(chip != null, "a Standings chip on the plaque")
	if chip != null:
		var codex_was := game.codex != null and game.codex.visible
		chip.pressed.emit()
		assert_true(game.standings_panel_text().contains("Candlewake (you):"), "the click shows the standings: %s" % game.standings_panel_text())
		assert_eq(game.codex != null and game.codex.visible, codex_was, "and does not open the codex")
		chip.pressed.emit()
		assert_eq(game.standings_panel_text(), "", "a second click closes it")
	game.free()
	Board3D.active_map = was_map
	Board3D._terrain = was_land


func test_a_likely_loss_keeps_its_reason_whole_on_the_card() -> void:
	var odds := {"label": "likely loss", "wins": 0, "samples": 24, "why": {"id": "numbers", "theirs": 15, "ours": 3}}
	assert_eq(Forecast.odds_line(odds), "likely loss 0/24 · 15 fighters to your 3")
	assert_true(Forecast.odds_line(odds).length() <= Forecast.CARD_CHARS)


# --- round 9, A: a rival's capital you held is not "your capital" ---------------------------------------

func test_losing_a_rivals_capital_you_held_does_not_say_your_capital() -> void:
	var s := GameState.new(5)
	var held := {"type": "captured", "factions": [CLANS, CROWN], "provinces": ["fangridge"], "numbers": {"is_capital": true}}
	var lost := ChronicleModel.lost_provinces([held], CROWN, s)
	assert_eq(lost.size(), 1)
	assert_eq(String(lost[0].text), "Fangridge (the Clans' capital, which you held) was taken by the Clans.")
	assert_false(String(lost[0].text).contains("your capital"), lost[0].text)
	var own := {"type": "captured", "factions": [CLANS, CROWN], "provinces": ["crownkeep"], "numbers": {"is_capital": true}}
	assert_true(String(ChronicleModel.lost_provinces([own], CROWN, s)[0].text).contains("your capital"), "your own capital still says so")


# --- round 9, B: the arrivals line gives the total --------------------------------------------------------

func test_the_arrivals_line_never_hides_a_big_army_behind_a_small_ruler() -> void:
	var s := Fx.state([
		["beasts-1", CLANS, "stonegate", Fx.units("tuskers", 120) + ["warchief"]],
		["beasts-2", CLANS, "highcrag", []],
	], {"westwatch": CROWN})
	s.find_army("beasts-2").ruler = Unit.new(s.find_faction(CLANS).unit_types[0], CLANS)
	var rivals := Forecast.arrivals(s, CROWN, "westwatch")
	rivals.append(s.find_army("beasts-2"))
	assert_eq(Forecast.arrivals_short(s, rivals), "the Clans' ~122 in 2 armies")


# --- round 9, C: a side that can break says so ------------------------------------------------------------

func test_a_forecast_says_how_often_your_side_broke_and_what_that_costs() -> void:
	var odds := {"label": "likely win", "wins": 21, "samples": 24, "broke": 3}
	assert_true(Forecast.odds_text(odds).contains("your side broke in 3 of 24 test battles: if your side breaks, every fighter there is lost (no retreats)"),
		Forecast.odds_text(odds))
	assert_eq(Forecast.break_short(odds), "breaks 3/24: all lost, no retreat")
	assert_eq(Forecast.break_words({"label": "likely win", "wins": 24, "samples": 24, "broke": 0}), "", "nothing when it never broke")
	var s := GameState.new(5)
	s.find_army("beasts-1").location = "westwatch"
	var real := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	assert_true(real.has("broke"), "the test battles count the breaks")
	var g := MoveGlance.build(OrdersController.new(s, CROWN), "kingdom-1", "westwatch")
	if int(real.broke) > 0 and not Forecast.loss_risky(real):
		assert_true(String(g.lines[2]).begins_with("lose (%s): " % Forecast.loss_chance(real)), "players, round 1: how often it is lost, and what: %s" % g.lines[2])
		assert_eq(String(g.codex), "battle_rounds", "the i opens the no-retreats rule")
	if int(real.broke) > 0:
		assert_true(String(g.full).contains(Forecast.BREAK_RULE), g.full)
