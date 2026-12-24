extends "res://tests/test_case.gd"
## Fresh players, round 2 (docs/cloud-run-1223-players.md): a game of three on a medium generated land with varied neutrals.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## The build screen said 14 gold a turn and the game paid 12: a Toll Company stood next door.
func test_the_build_screens_income_is_the_games() -> void:
	var tolled := 0
	for seed_no in range(1, 9):
		var config := {"players": [CROWN, CLANS, WAKE], "seed": seed_no, "map": MapGen.id_for(3, seed_no, "m"), "independents": true,
			"neutrals": NeutralData.VARIED, "rulers": true, "sieges": true}
		var game := GameScreen.starting_state(config)
		if game == null:
			continue
		var screen := load("res://ui/build_screen.tscn").instantiate() as BuildScreen
		screen.game_config = config
		var model := screen._seated_model()
		for fid in [CROWN, CLANS, WAKE]:
			var cap := game.find_faction(fid).capital
			var toll := func(st: GameState) -> Array: return Breakdown.province_income(st, cap).lines.filter(func(l): return String(l.label) == "Toll").map(func(l): return int(l.value))
			assert_eq(toll.call(model), toll.call(game), "seed %d, %s: the toll the game takes is on the build screen" % [seed_no, fid])
			tolled += 1 if NeutralRules.tolls_on(game, game.find_province(cap)).size() > 0 else 0
		screen.free()
	assert_true(tolled > 0, "fixture: some capital pays a toll")


## "Repeat last turn: 1 fang_sworn and 2 Tuskers".
func test_every_hired_commander_has_a_name_in_the_repeat_button() -> void:
	var s := GameState.create(5, [CLANS, CROWN], {"rulers": true, "sieges": true, "officers": true})
	for kind in OfficerRules.kinds(s.find_faction(CLANS)):
		assert_false(String(kind.name).contains("_"), "%s" % kind.name)
		assert_true(String(kind.name) != String(kind.id), "a name, not an id")


## A node whose preview is its own sentence says it once.
func test_a_research_hover_says_a_thing_once() -> void:
	assert_eq(PathView.with_preview("You take gold once.", "you take gold once"), "You take gold once.")
	assert_eq(PathView.with_preview("Tuskers +3 hit points.", "Tuskers 14 to 17"), "Tuskers +3 hit points. If researched: Tuskers 14 to 17.")


## The news's gold numbers left the board only when the column was drawn afresh: pressing the Plan's tab left both sets there.
func test_the_news_numbers_hide_with_the_news() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	_root().add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}})
	var hud := game.chronicle_hud
	hud.open()
	assert_true(hud.markers.visible, "on Read they show")
	hud.column.plan_tab.pressed.emit()
	assert_eq(hud.column.current_tab(), "plan")
	assert_false(hud.markers.visible, "on the Plan only the orders' numbers")
	hud.column.read_tab.pressed.emit()
	assert_true(hud.markers.visible, "and they come back")
	game.free()


## "March to" in the Armies panel, for an army that already has a march: the new one takes its place.
func test_the_armies_panels_march_replaces_the_old_one() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	_root().add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 4242, "ai": {CLANS: "normal"}})
	game.map.select_army("kingdom-1")
	var view := ArmyView.new(game.map)
	view._march("kingdom-1", "westwatch")
	assert_eq(game.map.orders.march_target("kingdom-1"), "westwatch")
	game.map.select_army("kingdom-1")
	view._march("kingdom-1", "highcrag")
	assert_eq(game.map.orders.march_target("kingdom-1"), "highcrag", "replaced")
	assert_eq(game.map.orders.orders().filter(func(o): return o is MoveOrder).size(), 1, "one march")
	game.map.select_army("kingdom-1")
	view._march("kingdom-1", "fangridge")
	assert_eq(game.map.orders.march_target("kingdom-1"), "highcrag", "a refused one leaves the march as it was")
	game.free()


## Why a commander costs more now, beside the prices.
func test_the_hire_heading_says_why_the_price_rose() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {"rulers": true, "sieges": true, "officers": true})
	var map := load("res://ui/map_screen.tscn").instantiate() as MapScreen
	_root().add_child(map)
	map.set_state(s, CROWN)
	map.select_province("crownkeep")
	map.cards.open_section("recruit", true)
	var said := String((map.cards.find_child("HireHeading", true, false) as Label).text)
	assert_eq(said.contains("gold more"), OfficerRules.surcharge(s, CROWN) > 0, said)
	map.free()
