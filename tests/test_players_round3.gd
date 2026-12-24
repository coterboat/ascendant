extends "res://tests/test_case.gd"
## Fresh players, round 3 (docs/cloud-run-1223-players.md): two games for two people at one computer, two of the three at 125%.

const CROWN := "kingdom"
const CLANS := "beasts"
const F := preload("res://tests/siege_fixtures.gd")


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## "LEAK CONFIRMED. It opens on "Storm" typed by the Crown on the previous seat. So the Clans know a storm is planned."
func test_the_codex_forgets_what_the_last_player_looked_up() -> void:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	_root().add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 5, "fog": true})
	game.codex.open("storm")
	game.codex.filter("Storm")
	game._rebuild_under_cover()  # Ready was pressed: the next player's screen is made under the cover
	assert_eq(game.codex._search.text, "", "nothing of the last search")
	assert_false(game.codex.visible)
	assert_false(game.note_playback(true) or game.note_playback(true) or game.note_playback(true), "and one player's skips never offer to skip both players' playbacks")
	game.free()


## "The Plan did not mention that my capital, losing it loses the game, would stand empty with rival armies next door."
func test_the_plan_warns_when_every_army_leaves_the_capital() -> void:
	var s: GameState = F.state([
		["kingdom-1", CROWN, "crownkeep", F.units("spearmen", 6)],
		["beasts-4", CLANS, "westwatch", F.units("war_bear", 3)],
	], {"westwatch": CLANS})
	assert_eq(ChronicleModel.capital_left_needs(s, CROWN, []), [], "nobody leaves")
	var out := ChronicleModel.capital_left_needs(s, CROWN, [MoveOrder.new("kingdom-1", "highcrag")])
	assert_eq(out.size(), 1)
	assert_true(String(out[0].text).contains("no army in Crownkeep") and String(out[0].text).contains("you lose the game"), out[0].text)
	assert_eq(ChronicleModel.capital_left_needs(s, CROWN, [MoveOrder.new("kingdom-1", "highcrag"), RecruitOrder.new("spearmen", "crownkeep")]), [], "one is raised there")
	s.find_army("beasts-4").location = "fangridge"
	assert_eq(ChronicleModel.capital_left_needs(s, CROWN, [MoveOrder.new("kingdom-1", "highcrag")]), [], "no rival near")


## "Repeat last turn: 1 siege_ram and 3 Knights".
func test_everything_that_can_be_bought_again_has_a_name() -> void:
	var s := GameState.create(5, [CROWN, CLANS], {"rulers": true, "sieges": true, "officers": true})
	for fid in [CROWN, CLANS]:
		var names := RecruitSection.unit_names(s, s.find_faction(fid))
		assert_true(names.has(SiegeRules.engine_type(fid).id), "%s: the engine too" % fid)
		for id in names:
			assert_false(String(names[id]).contains("_"), "%s: %s" % [id, names[id]])

