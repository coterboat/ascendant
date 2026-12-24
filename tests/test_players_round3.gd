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


## The Crown, turn 10: "~2 of 31 fall", and 12 fell: the Clans fought with two mandates fog had hidden. Unseen, the count is a "or more";
## seen, it is an "about".
func test_losses_against_an_unseen_build_are_a_minimum() -> void:
	var s := GameState.new(5)
	assert_true(s.setup_rulers(), "fixture: both rulers")
	var foe := Army.new()
	foe.id = "beasts-8"
	foe.owner = "beasts"
	foe.location = "westwatch"
	for i in 4:
		foe.units.append(Unit.new(s.armies.filter(func(a): return a.owner == "beasts" and not a.units.is_empty())[0].units[0].type, "beasts"))
	s.armies.append(foe)
	var mine: Army = s.find_army("kingdom-1")
	for i in 8:
		mine.units.append(Unit.new(mine.units[0].type, "kingdom"))
	assert_true(s.setup_fog(), "fixture: fog")
	var g := GameSession.new(s, ["kingdom", "beasts"], 21)
	var view := g.state_for("kingdom")
	assert_true(view.find_faction("beasts").mandates.is_empty(), "fixture: the build is hidden")
	var odds: Dictionary = OrdersController.new(view, "kingdom").march_odds("kingdom-1", "westwatch").odds
	assert_true(bool(odds.cost.get("hidden", false)), str(odds.get("cost")))
	odds.cost.fell = 2
	assert_true(Forecast.odds_tight(odds).contains(", mandates unseen · 2+ fall"), Forecast.odds_tight(odds))
	for words in [Forecast.odds_words(odds), Forecast.odds_short(odds), Forecast.odds_line(odds), Forecast.odds_text(odds)]:
		assert_true(String(words).contains("likely win") and String(words).contains(Forecast.UNSEEN), "every headline says it: %s" % words)
	assert_true(Forecast.cost_words(odds).contains("2 or more of your"), Forecast.cost_words(odds))
	view.find_faction("beasts").mandates.assign(["iron_discipline"])
	var known: Dictionary = OrdersController.new(view, "kingdom").march_odds("kingdom-1", "westwatch").odds
	assert_false(bool(known.cost.get("hidden", false)), "a mandate seen: an estimate again")
	assert_false(Forecast.odds_tight(known).contains(Forecast.UNSEEN), Forecast.odds_tight(known))


## Seen on this round's own after-picture: an army storming a fort was listed as "No orders".
func test_an_army_that_storms_is_not_idle() -> void:
	const Fx := preload("res://tests/siege_fixtures.gd")
	var s := Fx.state([["kingdom-2", "kingdom", "stonegate", Fx.units("knights", 9)], ["beasts-4", "beasts", "stonegate", Fx.units("tuskers", 3)]],
		{"stonegate": "beasts"})
	var orders := OrdersController.new(s, "kingdom")
	var row := func() -> Dictionary: return ArmyRoster.rows(s, "kingdom", orders).filter(func(r): return r.id == "kingdom-2")[0]
	assert_true(bool(row.call().idle), "besieging, no order given")
	assert_eq(orders.set_storm("stonegate", true), "")
	assert_false(bool(row.call().idle), "it storms")
	assert_eq(String(row.call().order_text), "Storm")
